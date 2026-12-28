param([ValidateSet('Web','Windows','Desktop','Headless','Capture','Build')] [string]$Target = 'Web',
    [switch]$Staged)
. "$PSScriptRoot/Environment.ps1"
& "$PSScriptRoot/Prepare.ps1"

# Build the real sibling project, but keep its NuGet, obj and bin local.
$source = (Resolve-Path '../MapSynth-CSharp').Path
$core = Join-Path $Scratch ('m-' + [IO.Path]::GetRandomFileName().Split('.')[0])
New-Item -ItemType Directory -Path $core | Out-Null
Copy-Item -LiteralPath "$source/MapSynth.csproj","$source/src" -Destination $core -Recurse
$env:MapSynthProject = [IO.Path]::GetFullPath("$core/MapSynth.csproj")
Get-ChildItem $core -Recurse -File | ForEach-Object {
    $name = [IO.Path]::GetRelativePath($core, $_.FullName)
    Assert-LabHash "$source/$name" (Get-FileHash $_.FullName).Hash
} | Set-Content "$Logs/core-$Target.txt"
$game = "$Root/lab"
dotnet build "$game/MapSynthLab.csproj" -c Debug | Tee-Object "$Logs/build.log"
if ($LASTEXITCODE) { throw 'Build failed' }
& $Editor --headless --path $game --import 2>&1 | Tee-Object "$Logs/import.log"
if ($LASTEXITCODE -or (Select-String -Path "$Logs/import.log" -Quiet -Pattern 'SCRIPT ERROR|Parse Error')) { throw 'Import failed' }
if ($Target -eq 'Build') { return }
if ($Target -eq 'Desktop') {
    & $Editor --path $game
    if ($LASTEXITCODE) { throw 'Desktop run failed' }
    return
}
$capture = @('--quit-after','900','--','--capture-native')
if ($Staged) { $capture += '--check-studio' }
if ($Target -eq 'Capture') {
    New-Item -ItemType Directory -Force "$Evidence/screens" | Out-Null
    $proc = Start-Process -FilePath $Editor -ArgumentList (@('--path', ('"' + $game + '"')) + $capture) -Wait -PassThru -WindowStyle Hidden -RedirectStandardOutput "$Logs/desktop.log" -RedirectStandardError "$Logs/desktop-errors.log"
    if ($proc.ExitCode -or !(Select-String -Path "$Logs/desktop.log" -Quiet -Pattern 'LAB baked') -or
        ($Staged -and !(Select-String -Path "$Logs/desktop.log" -Quiet -Pattern 'LAB PASS native studio')) -or
        (Select-String -Path "$Logs/desktop-errors.log" -Quiet -Pattern 'ERROR:') -or !(Test-Path "$Evidence/screens/native.png")) { throw 'Desktop capture failed' }
    return
}
if ($Target -eq 'Headless') {
    & $Editor --headless --path $game --quit-after 180 2>&1 | Tee-Object "$Logs/native.log"
    if ($LASTEXITCODE -or !(Select-String -Path "$Logs/native.log" -Quiet -Pattern 'LAB baked') -or
        (Select-String -Path "$Logs/native.log" -Quiet -Pattern 'ERROR:|LAB rejected')) { throw 'Native smoke failed' }
    return
}
if ($Target -eq 'Windows') {
    $template = "$env:APPDATA/Godot/export_templates/4.7.2.stable.mono/windows_release_x86_64.exe"
    if ((Get-Item -LiteralPath $template).VersionInfo.FileVersion -ne '4.7.2') { throw 'Expected the Godot 4.7.2 .NET Windows template' }
    Copy-Item -LiteralPath $template -Destination "$Scratch/templates/"
    $output = "$Evidence/windows"
    $exe = "$output/MapSynthLab.exe"
    New-Item -ItemType Directory -Force $output,"$Evidence/screens" | Out-Null
    # The console wrapper can outlive the editor after MSVC finishes. Wait
    # directly on the headless editor so we get the actual export exit code.
    $export = Start-Process -FilePath "$EditorRoot/Godot-dn2cpp.exe" -PassThru -WindowStyle Hidden `
        -ArgumentList '--headless','--path',('"' + $game + '"'),'--export-release','Windows',('"' + $exe + '"') `
        -RedirectStandardOutput "$Logs/windows-export.log" -RedirectStandardError "$Logs/windows-export-errors.log"
    $export.WaitForExit()
    $result = $export.ExitCode
    Get-ChildItem "$game/.godot/mono/temp/bin/dn2cpp/logs/*.log" | Sort-Object LastWriteTime |
        Select-Object -Last 1 | Copy-Item -Destination "$Logs/windows-detail.log"
    if ($result -or !(Test-Path $exe)) { throw "Windows export failed ($result). See $Logs/windows-export*.log" }
    Assert-LabHash $exe (Get-FileHash $template).Hash
    $start = Get-Date
    $proc = Start-Process -FilePath $exe -ArgumentList $capture -Wait -PassThru -WindowStyle Hidden -RedirectStandardOutput "$Logs/windows.log" -RedirectStandardError "$Logs/windows-errors.log"
    if ($proc.ExitCode -or (Get-Item -LiteralPath "$Evidence/screens/windows.png").LastWriteTime -lt $start -or
        !(Select-String -Path "$Logs/windows.log" -Quiet -Pattern 'LAB baked') -or
        ($Staged -and !(Select-String -Path "$Logs/windows.log" -Quiet -Pattern 'LAB PASS native studio')) -or
        (Select-String -Path "$Logs/windows-errors.log" -Quiet -Pattern 'ERROR:')) { throw 'Windows capture failed' }
    Get-ChildItem $output -Recurse -File | Select-Object Name,Length
    return
}
if ($Staged) { $Web = "$Scratch/web" }
New-Item -ItemType Directory -Force $Web | Out-Null
& $Editor --headless --path $game --export-release Web "$Web/index.html" 2>&1 | Tee-Object "$Logs/export.log"
$result = $LASTEXITCODE
Get-ChildItem "$game/.godot/mono/temp/bin/dn2cpp/logs/*.log" | Sort-Object LastWriteTime |
    Select-Object -Last 1 | Copy-Item -Destination "$Logs/export-detail.log"
if ($result -or !(Test-Path "$Web/libdn2cpp.wasm")) { throw "Web export failed ($result)" }
# Localize the startup screen even if WebGL or Wasm cannot start.
$startup = Get-Content -Raw lab/locales.json | ConvertFrom-Json -AsHashtable
foreach ($tag in $startup.Keys) {
    $copy = Get-Content -Raw "lab/i18n/$tag.json" | ConvertFrom-Json -AsHashtable
    $startup[$tag].strings = $copy.strings
}
$json = ConvertTo-Json -InputObject $startup -Compress -Depth 5 -EscapeHandling EscapeHtml
$page = Get-Content -Raw -LiteralPath "$Web/index.html"
$page.Replace('<!--LAB_LOCALES-->', $json) | Set-Content -NoNewline -Encoding utf8 "$Web/index.html"
Copy-Item -LiteralPath browser/lab.js,browser/lab.css,browser/JetBrainsMono-Regular.woff2,browser/JetBrainsMono-Italic.woff2 -Destination $Web
Get-ChildItem -LiteralPath $Web -File | Select-Object Name,Length
