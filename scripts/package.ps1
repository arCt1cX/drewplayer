# Builds the files of a release into release\: DrewPlayer-x.y.z-setup.exe and DrewPlayer-x.y.z-win-x64.zip
# Needs lib\libmpv-2.dll (scripts\get-libmpv.ps1) and Inno Setup 6 (winget install JRSoftware.InnoSetup).
# Usage:  powershell -ExecutionPolicy Bypass -File scripts\package.ps1
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'src\DrewPlayer\DrewPlayer.csproj'
$release = Join-Path $root 'release'
$app = Join-Path $release 'app'

if (-not (Test-Path (Join-Path $root 'lib\libmpv-2.dll'))) {
    throw "lib\libmpv-2.dll is missing. Run scripts\get-libmpv.ps1 first."
}
$iscc = @("$env:LOCALAPPDATA\Programs\Inno Setup 6", "${env:ProgramFiles(x86)}\Inno Setup 6", "$env:ProgramFiles\Inno Setup 6") |
    ForEach-Object { Join-Path $_ 'ISCC.exe' } | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw "Inno Setup 6 not found. Install it with: winget install JRSoftware.InnoSetup" }

$version = ([xml](Get-Content $project -Raw)).Project.PropertyGroup.Version | Where-Object { $_ } | Select-Object -First 1

Write-Host "Building DrewPlayer $version..." -ForegroundColor Cyan
if (Test-Path $app) { Remove-Item $app -Recurse -Force }
dotnet publish $project -c Release -r win-x64 --self-contained false `
    -p:PublishReadyToRun=true -p:DebugType=none -o $app -nologo -v q
if ($LASTEXITCODE -ne 0) { throw "Build failed" }
Copy-Item (Join-Path $root 'LICENSE') (Join-Path $app 'LICENSE.txt')
Copy-Item (Join-Path $root 'THIRD-PARTY-NOTICES.txt') $app

Write-Host "Zip..." -ForegroundColor Cyan
$zip = Join-Path $release "DrewPlayer-$version-win-x64.zip"
Compress-Archive (Join-Path $app '*') $zip -Force

Write-Host "Installer..." -ForegroundColor Cyan
& $iscc /Qp "/DAppVersion=$version" "/DSourceDir=$app" "/DOutputDir=$release" (Join-Path $PSScriptRoot 'installer.iss')
if ($LASTEXITCODE -ne 0) { throw "Installer build failed" }

Get-ChildItem $release -File -Filter "DrewPlayer-$version-*" | ForEach-Object {
    Write-Host ("{0}  {1:N1} MB  SHA-256 {2}" -f $_.Name, ($_.Length / 1MB), (Get-FileHash $_.FullName).Hash) -ForegroundColor Green
}
