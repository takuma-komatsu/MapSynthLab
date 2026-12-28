param([switch]$Staged, [switch]$NormalOnly)
. "$PSScriptRoot/Environment.ps1"
if ($Staged) { $Web = "$Scratch/web" }
$mono = "$Root/lab/.godot/mono"
$build = "$mono/dn2cpp/build/web-ExportRelease-win-x64"
$gen = "$mono/dn2cpp/gen/web-ExportRelease"
$bin = "$mono/temp/bin/ExportRelease/win-x64"

function Get-EntryHash($zip, $name) {
    $stream = $zip.GetEntry($name).Open()
    try { (Get-FileHash -InputStream $stream).Hash } finally { $stream.Dispose() }
}

function Test-WebArtifacts {
    $details = Get-Content "$Logs/export-detail.log" -Raw
    foreach ($part in 'Lua.dll','MapSynth.dll','MapSynthLab.dll','--dotnet-module','--project-root', 'web-ExportRelease') {
        if (!$details.Contains($part)) { throw "Missing dn2cpp link evidence for $part" }
    }
    if (!(Select-String -Quiet -SimpleMatch 'wasm import closure verified: libdn2cpp.wasm' "$Logs/export.log") -or
        !(Select-String -Quiet -SimpleMatch 'DN2CPP_WASM_SIMD:BOOL=ON' "$build/CMakeCache.txt") -or
        !(Select-String -Quiet -SimpleMatch '-msimd128' "$build/build.ninja")) { throw 'Check Wasm link or SIMD settings' }

    $symbols = @('Baker::Filter','Lab.Recipe::Compile','Lua.Runtime.LuaVirtualMachine::ExecuteClosureAsync',
        'MapSynth.Rock::Grow','MapSynth.Bark::Grow','MapSynth.Ground::Grow','MapSynth.Noise::Fbm',
        'MapSynth.Material::GetAlbedoRgba8','MapSynth.Material::GetNormalRgba8')
    $pattern = '^// (' + (($symbols | ForEach-Object { [regex]::Escape($_) }) -join '|') + ')$'
    $hits = Select-String -Path "$gen/generated_b*.cpp","$gen/generated_hot.cpp" -Pattern $pattern
    foreach ($name in $symbols) {
        $hit = $hits | Where-Object Line -eq "// $name" | Select-Object -First 1
        if (!$hit) { throw "Missing emitted $name" }
        "$($hit.Filename) line $($hit.LineNumber) $name"
    }
    $html = Get-Content "$Web/index.html" -Raw
    if (!$html.Contains('threads:false') -or !$html.Contains('"gdextensionLibs":["libdn2cpp.wasm"]') -or
        $html -match '_framework|dotnet\.js') { throw 'Unexpected bootstrap' }
    "PASS Web Release, single-threaded, SIMD, import closure and C++ entry points"
    $luaHash = 'C52EEE64D1AE91EA875FCD58A9B9B7BC1E28FE62B9E1C20043DD80266DE036F9'
    Assert-LabHash "$env:NUGET_PACKAGES/luacsharp/0.5.8/lib/net8.0/Lua.dll" $luaHash
    Assert-LabHash "$bin/Lua.dll" $luaHash
    $zip = [IO.Compression.ZipFile]::OpenRead("$Scratch/templates/godot_web_release.zip")
    try {
        foreach ($name in 'godot.wasm','godot.side.wasm','godot.js','godot.audio.worklet.js','godot.audio.position.worklet.js') {
            Assert-LabHash "$Web/$($name.Replace('godot','index'))" (Get-EntryHash $zip $name)
        }
    } finally { $zip.Dispose() }
    Assert-LabHash "$Web/libdn2cpp.wasm" (Get-FileHash "$mono/dn2cpp/stage/web-ExportRelease-win-x64/libdn2cpp.wasm").Hash
    $browser = 'lab.js','lab.css','JetBrainsMono-Regular.woff2','JetBrainsMono-Italic.woff2'
    foreach ($name in $browser) { Assert-LabHash "$Web/$name" (Get-FileHash "browser/$name").Hash }
    $files = Get-ChildItem -LiteralPath $Web -Force
    $allowed = 'index.html','index.png','index.pck','index.wasm','index.side.wasm','index.js',
        'index.audio.worklet.js','index.audio.position.worklet.js','libdn2cpp.wasm'
    if (Compare-Object $files.Name ($allowed + $browser) -CaseSensitive) { throw 'Unexpected export contents' }
    foreach ($file in $files) { "$($file.Name) $($file.Length) bytes" }
    $wasm = $files | Where-Object Extension -eq '.wasm'
    "Total Wasm $(($wasm | Measure-Object -Property Length -Sum).Sum) bytes"
    "Total static site $(($files | Measure-Object -Property Length -Sum).Sum) bytes"
}

function Test-RecipeZip($folder, [int]$size, [switch]$AllMaps) {
    $zip = [IO.Compression.ZipFile]::OpenRead("$folder/material.zip")
    try {
        "Verifying $folder/material.zip"
        $names = 'albedo.png','normal.png','roughness.png','height.png','recipe.lua'
        if (Compare-Object $zip.Entries.FullName $names) { throw 'Unexpected archive contents' }
        foreach ($name in $names) {
            $entry = $zip.GetEntry($name)
            if ($name.EndsWith('.png')) {
                $stream = $entry.Open()
                try {
                    $header = [byte[]]::new(24)
                    $stream.ReadExactly($header,0,24)
                    $expected = '89504E470D0A1A0A0000000D49484452' + ($size.ToString('X8') * 2)
                    if ([Convert]::ToHexString($header) -ne $expected) { throw "Expected a $size PNG for $name" }
                } finally { $stream.Dispose() }
            }
            if ($AllMaps -or $name -in 'albedo.png','recipe.lua') { Assert-LabHash "$folder/$name" (Get-EntryHash $zip $name) }
            "$name $($entry.Length) bytes"
        }
    } finally { $zip.Dispose() }
}

Test-WebArtifacts | Tee-Object "$Logs/sizes-and-hashes.txt"
& $Editor --headless --path lab --script "$PSScriptRoot/preview-mesh.gd" 2>&1 | Tee-Object "$Logs/preview-mesh.log"
if ($LASTEXITCODE -or !(Select-String -Path "$Logs/preview-mesh.log" -Quiet -Pattern '^PASS .* triangles')) {
    throw 'Preview mesh checks failed'
}
$checks = @()
if ($NormalOnly) { $checks += '--normal' }
dotnet run --project checks -c Release -p:RestoreLockedMode=true -- @checks | Tee-Object "$Logs/recipes.log"
if ($LASTEXITCODE) { throw 'Lua checks failed' }
node tools/chrome.mjs "$Web/" "$Evidence" @checks
if ($LASTEXITCODE) { throw 'Chrome checks failed' }
node tools/credits.mjs "$Web/" "$Evidence"
if ($LASTEXITCODE) { throw 'Credits checks failed' }
node tools/catalog.mjs "$Web" "$Evidence"
if ($LASTEXITCODE) { throw 'Catalog render checks failed' }
Test-RecipeZip $Evidence 512 | Tee-Object "$Logs/download.txt"
Test-RecipeZip "$Evidence/replay" 256 -AllMaps | Tee-Object "$Logs/download.txt" -Append
