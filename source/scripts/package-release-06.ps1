param(
    [Parameter(Mandatory=$true)][string]$PreviousInventory
)
$ErrorActionPreference='Stop'
$root=Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$release=Join-Path $root 'dist/public-0.6'
$launcher=Join-Path $root 'dist/launcher-0.6/PES 6 Launcher.exe'
$bridge=Join-Path $root 'dist/launcher-0.5.1/PES 6 Launcher.exe'
foreach($build in @(@($launcher,'0.6'),@($bridge,'0.5.1'))){
    if(!(Test-Path -LiteralPath $build[0] -PathType Leaf) -or
        [Diagnostics.FileVersionInfo]::GetVersionInfo($build[0]).ProductVersion -ne $build[1]){
        throw "Falta el launcher compilado $($build[1]): $($build[0])"
    }
}

& (Join-Path $PSScriptRoot 'package-public-update.ps1') -ProjectRoot (Join-Path $release 'runtime-base') -Version 0.6 `
    -RuntimeInventory (Join-Path $release 'runtime-base-files.json') -PreviousInventory $PreviousInventory

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$bridgeFolder=Join-Path $release 'bridge-0.5.1'
New-Item -ItemType Directory -Path $bridgeFolder -Force | Out-Null
$zipName='PES6-Launcher-0.5.1.zip'
$zipPath=Join-Path $bridgeFolder $zipName
$inventory=@{version='0.5.1';remove=@();files=@()}
$digest=(Get-FileHash -LiteralPath $bridge).Hash.ToLowerInvariant()
$length=(Get-Item -LiteralPath $bridge).Length
$zip=[IO.Compression.ZipFile]::Open($zipPath,[IO.Compression.ZipArchiveMode]::Create)
try{
    foreach($relative in 'PES 6 Launcher.exe','PES 6.exe','bin/PES 6 Launcher.exe','bin/PES 6.exe'){
        [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$bridge,$relative)
        $inventory.files+=@{path=$relative;size=$length;sha256=$digest}
    }
    $writer=[IO.StreamWriter]::new($zip.CreateEntry('update-inventory.json').Open(),[Text.UTF8Encoding]::new($false))
    try{$writer.Write((ConvertTo-Json $inventory -Depth 6))}finally{$writer.Dispose()}
}finally{$zip.Dispose()}
$asset=@{name=$zipName;url="https://github.com/pr7games/PES-6-Definitivo/releases/download/v0.5.1/$zipName"
    size=(Get-Item -LiteralPath $zipPath).Length;sha256=(Get-FileHash -LiteralPath $zipPath).Hash.ToLowerInvariant()}
$feed=@{schemaVersion=2;version='0.5.1';minimumLauncher='0.3';packages=@($asset)}
[IO.File]::WriteAllText((Join-Path $bridgeFolder 'latest.json'),(ConvertTo-Json $feed -Depth 6),[Text.UTF8Encoding]::new($false))