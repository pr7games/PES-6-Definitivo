function Get-Pes6RuntimeFiles([string]$Root) {
    $files=[Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    function Add-File([string]$relative) {
        if(!(Test-Path -LiteralPath (Join-Path $Root $relative) -PathType Leaf)){throw "Falta recurso de juego: $relative"}
        [void]$files.Add($relative)
    }
    function Add-Matching([string]$folder,[string]$pattern) {
        $directory=Join-Path $Root $folder
        if(!(Test-Path -LiteralPath $directory)){return}
        foreach($f in Get-ChildItem -LiteralPath $directory -File -Recurse){
            $local=$f.FullName.Substring($directory.Length+1).Replace('\','/')
            if($local -match $pattern){Add-File ($f.FullName.Substring($Root.Length+1))}
        }
    }
    foreach($f in @('PES 6.exe','PES 6 Launcher.exe','bin\probar-pes6.ps1','bin\display-config.ps1','docs\PES6-NOTICE.txt','docs\THIRD_PARTY_RENDERER.md',
        'bin\scripts\start-native-runtime.ps1')){Add-File $f}
    Add-Matching 'bin\launcher-assets' '.'
    Add-File '.project-layout.json'
    Add-File 'bin\Ensure-Layout.ps1'
    Add-File 'bin\scripts\neural-rendering.ps1'
    Add-File 'bin\scripts\pes6-neural-rendering.py'
    Add-File 'data\neural-rendering\config.json'
    Add-Matching 'bin\neural-rendering' '^(?!.*(?:__pycache__|\.pyc$|\.log$|/tests?/)).+'
    Add-Matching 'data\audio' '^net/net-\d+\.wav$'
    Add-Matching 'data\balls' '(?:\.bundle$|^selection\.txt$)'
    foreach($m in [regex]::Matches([IO.File]::ReadAllText((Join-Path $Root 'source\native\src\cloth_variant_map.h')),'"([^"]+\.bin)"')){
        Add-File ('data\cloth\models\'+$m.Groups[1].Value)
    }
    foreach($entry in 2753..2816){
        Add-File "data\cloth\models\crest-stock-$entry.bin"
        Add-File "data\cloth\models\crest-reactive-$entry.bin"
    }
    Add-Matching 'data\graphics\soft-crowd' '(?:\.we$|^sources\.txt$)'
    Add-Matching 'data\loading-logo\packages' '\.(?:bin|txt)$'
    Add-Matching 'data\loading-logo' '^\d{2}\.we$'
    Add-Matching 'data\menu-carousel' '^(?:0[1-9]|10)\.we$'
    Add-Matching 'data\credits' '^0[1-5]\.we$'
    Add-File 'data\selector\catalog.txt'
    Add-Matching 'data\selector\groups' '^[^/]+\.we$'
    foreach($name in @('asset-runtime.txt','openplay-frequency.txt','openplay-shot-trial.txt','player-appearance.txt','expanded-player-edits.bin','stadiums.txt','team-info.txt','team-management.txt')){
        $relative='data\editor\'+$name
        if(Test-Path -LiteralPath (Join-Path $Root $relative)){Add-File $relative}
    }
    Add-Matching 'data\db\registro' '^(?:registro|estadios)\.txt$'
    Add-Matching 'data\leagues' '^[^/]+/(?:enabled|league\.txt|player-edits\.bin|catalog\.json|names\.txt|players\.bin|teams\.bin|selector-[^/]+\.we|previews/[^/]+\.bin)$'
    Add-Matching 'data\editor\crests' '^crests-271[01](?:-native)?\.bin$'
    Add-Matching 'data\editor\imported-heads' '^\d+\.bin$'
    Add-Matching 'data\editor\kit-fonts' '^\d+\.bin$'
    Add-Matching 'data\editor\kit-designs' '^pes2008-(?:shirts|shorts|socks|armbands)/\d+\.bundle$'
    Add-Matching 'data\editor\assets' '\.bin$'
    Add-Matching 'data\editor\boots' '(?:\.(?:we|rgba)$|^packages/[^/]+\.bin$|^(?:names|hidden-in-game)\.txt$)'
    Add-Matching 'data\editor\boot-previews' '\.(?:we|rgba)$'
    Add-Matching 'data\editor\coaches' '\.we$'
    Add-Matching 'data\editor\motion-recipes' '\.(?:p6motion|motion|contact|gameplay|bundle|bin|txt)$'
    Add-File 'data\editor\motion-recipes\pes2013-selectable\legacy-v8.json'
    Add-Matching 'data\editor\kits\packages' '\.bin$'
    Add-Matching 'data\editor\kit-previews' '\.(?:bin|txt)$'
    Add-Matching 'data\editor\callnames' '\.(?:bin|tsv)$'
    Add-Matching 'data\editor\competitions' '^(?:(?:logos|names|textures)\.txt|packages/[^/]+\.bin|textures/[^/]+\.we|league-selector/[^/]+\.we|presentation/.*\.(?:bin|we|txt))$'
    Add-Matching 'data\patches\fonts' '\.bin$'
    Add-Matching 'data\patches\kits\fonts' '\.bin$'
    Add-Matching 'data\patches\kits\packages' '\.bin$'
    Add-Matching 'data\patches\kits\previews\hd' '\.bin$'
    Add-Matching 'data\patches\premier-clubs' '^(?:packages/[^/]+\.bin|\d+-\d+\.we|emblems_64x64\.pack)$'
    # Every added stadium is a folder with its own stadium.txt.
    Add-File 'data\stadiums\preview.bundle'
    # Packed base stadiums; loose folders below only hold what is newer.
    if(Test-Path -LiteralPath (Join-Path $Root 'game\stadiums.img')){Add-File 'game\stadiums.img'}
    foreach($venue in Get-ChildItem -LiteralPath (Join-Path $Root 'data\stadiums') -Directory){
        if(-not(Test-Path -LiteralPath (Join-Path $venue.FullName 'stadium.txt'))){continue}
        Add-Matching ('data\stadiums\'+$venue.Name) '^(?:stadium\.txt|environment\.bin|(?:(?:variant|literal)-[0-5](?:-winter)?|variant-[0-5](?:-winter)?-golden|variant-4(?:-winter)?-v04|lighting-\d+|preview)\.bundle)$'
    }
    Add-Matching 'data\stadiums\global-adboards' '^sources\.txt$'
    Add-Matching 'data\stadiums\native-lighting' '^lighting-\d+\.bundle$'
    Add-Matching 'data\stadiums\pes2009-nets' '^(?:nets\.bundle|original-(?:rdata|data)\.bin|(?:positions|indices|draw-map|physics)-[01]\.bin)$'
    Add-Matching 'data\stadiums\pes2009-pitches' '^stadium-[0-7]/variant-(?:(?:[0-5]|dusk-wet)(?:-winter)?(?:-golden)?|4(?:-winter)?-v04)\.bundle$'
    Add-Matching 'data\stadiums\sunset' '^(?:lighting-\d+|stadium-[0-7]-sky(?:-winter)?)\.bundle$'
    foreach($relative in @('data\stadiums\lighting-gain-percent.txt','data\stadiums\konami\preferred-hour.txt','data\camera-wide.txt')){
        if(Test-Path -LiteralPath (Join-Path $Root $relative)){Add-File $relative}
    }
    $files | Sort-Object
}
