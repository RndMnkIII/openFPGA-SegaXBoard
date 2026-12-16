# Run from the repository with PowerShell 7 on Windows after build_bitstream.py.
param([string]$OutputDirectory=(Join-Path $PSScriptRoot 'dist'))
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$version='0.1.2'
$out=Join-Path $OutputDirectory "EmDav-Sega-X-Board-v$version"
if(Test-Path $out){throw 'Choose a fresh output directory.'}
$original="$PSScriptRoot\Cores\EmDav.SegaXMulti"
$hash=(Get-FileHash "$original\bitstream.rbf_r").Hash
New-Item "$out\Platforms\_images","$out\Cores","$out\Assets\segaxmulti\common","$out\tools" -ItemType Directory -Force|Out-Null
Copy-Item "$PSScriptRoot\Assets\segaxmulti\*.json" "$out\Assets\segaxmulti"
Copy-Item "$PSScriptRoot\Platforms\segaxmulti.json" "$out\Platforms"
Copy-Item "$PSScriptRoot\Platforms\_images\segaxmulti.bin" "$out\Platforms\_images"
Copy-Item "$PSScriptRoot\tools\games.json","$PSScriptRoot\tools\build_roms.py" "$out\tools"
foreach($file in 'CREDITS.md','LICENSE','LICENSE-bridge.txt','README.md','Analogizer.md','banner.svg'){Copy-Item "$PSScriptRoot\$file" $out}
New-Item -ItemType Directory -Force "$out\docs" | Out-Null
Copy-Item "$PSScriptRoot\docs\loffire-*.png" "$out\docs"
$guide=Get-Content "$out\README.md" -Raw
$guide=$guide.Replace('](screenshots/',"](https://raw.githubusercontent.com/emdavfpga-code/openFPGA-SegaXBoard/v$version/screenshots/")
$guide|Set-Content "$out\README.md" -Encoding utf8NoBOM
$mark=[IO.MemoryStream]::new()
$platformImage=[IO.File]::ReadAllBytes("$out\Platforms\_images\segaxmulti.bin")
$mark.Write($platformImage,122430,49500)
function Write-PlatformCard($id,$name,$subtitle){
    $canvas=[Drawing.Bitmap]::new(521,165)
    $g=[Drawing.Graphics]::FromImage($canvas)
    $g.Clear([Drawing.Color]::White)
    $g.TextRenderingHint=[Drawing.Text.TextRenderingHint]::AntiAliasGridFit
    $ink=[Drawing.SolidBrush]::new([Drawing.Color]::FromArgb(103,103,103))
    $size=29
    do{
        $size--
        $font=[Drawing.Font]::new('Arial',$size,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
        if($g.MeasureString($name.ToUpperInvariant(),$font).Width -le 334){break}
        $font.Dispose()
    }while($size -gt 15)
    $sub=[Drawing.Font]::new('Arial',17,[Drawing.FontStyle]::Bold,[Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($name.ToUpperInvariant(),$font,[Drawing.Brushes]::Black,166,48)
    $g.FillRectangle($ink,170,112,331,3)
    $g.DrawString($subtitle,$sub,$ink,168,122)
    $g.Dispose()
    $ink.Dispose()
    $font.Dispose()
    $sub.Dispose()
    $pixels=[byte[]]::new(171930)
    $mark.ToArray().CopyTo($pixels,122430)
    for($x=150;$x -lt 521;$x++){
        for($y=0;$y -lt 165;$y++){
            $pixels[2*((520-$x)*165+$y)]=255-$canvas.GetPixel($x,$y).R
        }
    }
    $canvas.Dispose()
    [IO.File]::WriteAllBytes("$out\Platforms\_images\$id.bin",$pixels)
}



function Write-Definition($value,$path){
    $value|ConvertTo-Json -Depth 32 -Compress|Set-Content $path -Encoding utf8NoBOM
}
$games=Get-Content "$out\tools\games.json" -Raw|ConvertFrom-Json -AsHashtable
$titles=@{abcop='A.B. Cop';aburner131='After Burner';aburner2='After Burner II';gpriders='GP Rider';lastsurv='Last Survivor';loffire='Line of Fire';rachero='Racing Hero';smgp='Super Monaco GP';thndrbld='Thunder Blade'}
$years=@{abcop=1990;aburner131=1987;aburner2=1987;gpriders=1990;lastsurv=1989;loffire=1989;rachero=1990;smgp=1989;thndrbld=1987}
foreach($key in (@('multi')+@($games.Keys))){
    $multi=$key -eq 'multi'
    $short=if($multi){'SegaXMulti'}else{"SegaX$key"}
    $folder="$out\Cores\EmDav.$short"
    New-Item $folder -ItemType Directory|Out-Null
    foreach($file in 'audio.json','core.json','data.json','input.json','interact.json','video.json','variants.json','info.txt','bitstream.rbf_r'){
        Copy-Item "$original\$file" $folder
    }
    if((Get-FileHash "$folder\bitstream.rbf_r").Hash -ne $hash){throw $short}
    if($multi){continue}
    $id="sx$key"
    $name=$titles[$key]
    if(!$name -or $id.Length -gt 15){throw "Invalid game $key"}
    New-Item "$out\Assets\$id\common" -ItemType Directory -Force|Out-Null
    Write-PlatformCard $id $name 'SEGA X BOARD'
    Write-Definition @{platform=@{name=$name;year=$years[$key];manufacturer='Sega';category='Arcade'}} "$out\Platforms\$id.json"
    $core=Get-Content "$original\core.json" -Raw|ConvertFrom-Json
    $m=$core.core.metadata
    $m.shortname=$short
    $m.platform_ids=@($id,'analogizer')
    $m.description="$name | Sega X Board | Port by EmDav"
    Write-Definition $core "$folder\core.json"
    $data=Get-Content "$original\data.json" -Raw|ConvertFrom-Json
    $analogizer=$data.data.data_slots|Where-Object id -eq 10
    $rom=$data.data.data_slots[1]
    $backup=$data.data.data_slots|Where-Object id -eq 2
    $rom.id=0
    $rom.parameters='0x8'
    $rom|Add-Member -NotePropertyName filename -NotePropertyValue "$key.rom"
    # backup RAM stays third: core_top.sv writes its size at data slot index 2
    $data.data.data_slots=@($rom,$analogizer,$backup)
    Write-Definition $data "$folder\data.json"
    (Get-Content "$original\info.txt" -Raw).Replace('EmDav | Sega X Board',"$name | EmDav | Sega X Board")|Set-Content "$folder\info.txt" -Encoding utf8NoBOM
}
[IO.Compression.ZipFile]::CreateFromDirectory($out,"$out.zip")
Get-FileHash "$out.zip"
