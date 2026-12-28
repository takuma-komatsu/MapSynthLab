. "$PSScriptRoot/Environment.ps1"
# Unmodified files from https://github.com/JetBrains/JetBrainsMono/releases/tag/v2.304
Assert-LabHash 'browser/JetBrainsMono-Regular.woff2' 'a9cb1cd82332b23a47e3a1239d25d13c86d16c4220695e34b243effa999f45f2'
Assert-LabHash 'browser/JetBrainsMono-Italic.woff2' 'cb6a1b246318ed3885d7dffa14a2609297fe80e9b8e500bea33b52fa312a36a4'
Assert-LabHash 'lab/fonts/JetBrainsMono-Regular.ttf' 'a0bf60ef0f83c5ed4d7a75d45838548b1f6873372dfac88f71804491898d138f'
Assert-LabHash 'lab/licenses/JetBrainsMono.txt' '30f0c136e3c88e422d0791acd97238870f9054a9729bc34cf2ff0d4ed8cac4ad'

$Release = '4.7.2-dn2cpp.19.5'
$DefaultBundle = "$Root/deps/godot-$Release-web-templates.zip"
$Stage = [IO.Path]::GetFullPath(($env:MAPSYNTH_GODOT ?? 'deps/Godot-dn2cpp'), $Root)
$Bundle = [IO.Path]::GetFullPath(($env:MAPSYNTH_WEB_TEMPLATES ?? $DefaultBundle), $Root)
if (!(Test-Path -LiteralPath "$Stage/RELEASE.txt" -PathType Leaf)) {
    throw "Missing $Stage/RELEASE.txt. Set MAPSYNTH_GODOT to the extracted Godot-dn2cpp editor directory."
}
if (!(Test-Path -LiteralPath $Bundle -PathType Leaf)) {
    throw "Missing $Bundle. Set MAPSYNTH_WEB_TEMPLATES to the Web templates ZIP for $Release."
}

# Require the ZIP's sidecar, the checked-in release record and the editor to agree.
$meta = Get-Content -LiteralPath "$Stage/RELEASE.txt"
$provenance = (Get-Content -LiteralPath "$Bundle.provenance" -Raw).Trim()
$expected = (Get-Content -LiteralPath "$DefaultBundle.provenance" -Raw).Trim()
if ($meta -cnotcontains "release=$Release" -or $meta -cnotcontains "engine_provenance=$provenance" -or
    $provenance -cne $expected) { throw "Editor or Web template provenance does not match $Release." }
$meta | Tee-Object "$Logs/release.txt"
Assert-LabHash $Bundle '8c46b30e971fcad18d276ead0a085f158bd9d519d3ab5b0920334d4313f9910c'
if (!(Test-Path -LiteralPath "$EditorRoot/._sc_")) {
    robocopy $Stage $EditorRoot /E /XJ /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null
    if ($LASTEXITCODE -ge 8) { throw 'Editor copy failed' }
    New-Item -ItemType File -Path "$EditorRoot/._sc_" | Out-Null
}
Assert-LabHash "$EditorRoot/GodotSharp/Dn2Cpp/bin/dn2cpp.exe" '310A1B411E2BDB6993A9F313D300104B486A6D109C9A626783A60B3B81AD42D3'
# NuGet.Config uses this editor copy, including on subsequent builds.
$files = 'Godot-dn2cpp.exe','Godot-dn2cpp.console.exe','GodotSharp/Dn2Cpp/bin/Dn2Cpp.Runtime.dll','GodotSharp/Dn2Cpp/bin/dn2cpp.exe'
$files += Get-ChildItem -LiteralPath "$Stage/GodotSharp/Tools/nupkgs" -Filter '*.nupkg' -File |
    ForEach-Object { "GodotSharp/Tools/nupkgs/$($_.Name)" }
foreach ($file in $files) {
    Assert-LabHash "$EditorRoot/$file" (Get-FileHash -LiteralPath "$Stage/$file").Hash
}
[IO.Compression.ZipFile]::ExtractToDirectory($Bundle, "$Scratch/templates", $true)
& $Editor --version
if ($LASTEXITCODE) { throw 'Editor failed to start' }
