param([switch]$UpdatePackage, [string]$OutputDirectory, [string]$Icon, [switch]$UpdateBridge06, [string]$SourceDirectory, [switch]$Release07, [switch]$UpdateBridge07)
$ErrorActionPreference='Stop'
if(-not $OutputDirectory){$OutputDirectory=Join-Path $PSScriptRoot 'dist\launcher-0.3.1'}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$sourceDir=if($SourceDirectory){$SourceDirectory}else{Join-Path $PSScriptRoot 'source\launcher-src'}
if($UpdateBridge06 -and !$UpdatePackage){throw 'El puente 0.6 requiere -UpdatePackage.'}
if($UpdateBridge07 -and (!$UpdatePackage -or $Release07 -or $UpdateBridge06)){throw 'El puente 0.7 requiere -UpdatePackage y un solo perfil.'}
if($Release07 -and $UpdateBridge06){throw 'Selecciona un solo perfil de launcher.'}
$compilerArgs=@('/nologo','/codepage:65001','/target:winexe','/optimize+','/platform:anycpu',('/out:'+(Join-Path $OutputDirectory 'PES 6 Launcher.exe')),('/win32manifest:'+(Join-Path $sourceDir 'app.manifest')),'/reference:System.dll','/reference:System.Drawing.dll','/reference:System.Windows.Forms.dll','/reference:System.Core.dll','/reference:System.Web.Extensions.dll','/reference:System.IO.Compression.dll','/reference:System.IO.Compression.FileSystem.dll')
if($UpdatePackage){$compilerArgs+='/define:UPDATE_PACKAGE_BUILD'}
if($UpdateBridge06){$compilerArgs+='/define:UPDATE_BRIDGE_06'}
if($UpdateBridge07){$compilerArgs+='/define:UPDATE_BRIDGE_07'}
if($Release07){$compilerArgs+='/define:RELEASE_07'}
if($Icon){$compilerArgs+=('/win32icon:'+$Icon)}
$compilerArgs+=@(Get-ChildItem -LiteralPath $sourceDir -Filter '*.cs' -File | ForEach-Object {$_.FullName})
& $compiler @compilerArgs
if($LASTEXITCODE -ne 0){throw 'Fallo la compilacion del launcher'}
Copy-Item -LiteralPath (Join-Path $OutputDirectory 'PES 6 Launcher.exe') -Destination (Join-Path $OutputDirectory 'PES 6.exe') -Force
Write-Output $OutputDirectory
