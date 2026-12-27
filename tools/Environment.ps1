$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath "$PSScriptRoot/..").Path
Set-Location -LiteralPath $Root
$Scratch = "$Root/tmp"
$EditorRoot = "$Scratch/e"
$Editor = "$EditorRoot/Godot-dn2cpp.console.exe"
$Web = "$Root/artifacts/web"
$Evidence = if ($Staged) { "$Root/artifacts/expansion" } else { "$Root/artifacts" }
$Logs = "$Evidence/logs"
New-Item -ItemType Directory -Force "$Scratch/t","$Scratch/home",$Logs | Out-Null
$env:TEMP = $env:TMP = "$Scratch/t"
$env:DOTNET_CLI_HOME = "$Scratch/home"
$env:NUGET_PACKAGES = "$Scratch/pkg"
$env:NUGET_HTTP_CACHE_PATH = "$Scratch/http"
$env:DOTNET_CLI_TELEMETRY_OPTOUT = '1'
$env:DOTNET_NOLOGO = '1'
$env:DOTNET_SKIP_FIRST_TIME_EXPERIENCE = '1'
$env:DOTNET_GENERATE_ASPNET_CERTIFICATE = 'false'
$env:DOTNET_CLI_WORKLOAD_UPDATE_NOTIFY_DISABLE = '1'
$env:PYTHONDONTWRITEBYTECODE = '1'
$env:MSBUILDDISABLENODEREUSE = '1'

function Assert-LabHash($Path,$Hash) {
    if ((Get-FileHash -LiteralPath $Path).Hash -ne $Hash) { throw "Wrong version of $Path" }
    "Verified $Hash  $Path"
}
