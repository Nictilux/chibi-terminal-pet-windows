param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('xiao', 'venti')]
    [string]$Character,
    [string]$SourceFolder
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

$characters = @{
    xiao = @{
        name = 'Xiao'
        guid = '{71b25a2d-c65c-48d8-ba7b-fa09664b0352}'
        folder = 'XiaoCatboy'
        sampleStep = 4.25
        dimensions = [Drawing.Size]::new(30, 30)
        frames = [ordered]@{
            'shime2.png'  = 'B63E7767FBBCEC67B4B0A901AB74408AC90A7561521CEB7F94752DFB0CEED0B3'
            'shime3.png'  = 'EECBD84F5F344C0714C7F99E3A4E75E2875993026416A8830796AFC8D4CF190F'
            'shime11.png' = '3A96546EA1C25BD18C0A08EDDEA9A0301D29207377599C82993F6BE4DDB07720'
            'shime21.png' = 'C903F6A879587777879B50F83C52DBCA2658402CE9102E765DFDB8A97C3A6E28'
        }
    }
    venti = @{
        name = 'Venti'
        guid = '{c640db5d-90d6-4f4c-b265-1d476c0a0575}'
        folder = 'Genshin_Impact_Venti'
        sampleStep = 2.25
        dimensions = [Drawing.Size]::new(60, 60)
        frames = [ordered]@{
            'shime1.png'  = 'D1BB0ED33885E391B3F662C41CA93715B6881D42DC62C211A3289B3C2D5756B8'
            'shime3.png'  = '85896C778848143FB84D490E7ACE5CE623DCA12927BFBE0D5231D033547F368F'
            'shime11.png' = '1ECA3A1A65B97557CA6C9B6AC9D261CF622EB214D6ECA1B1E333B3AD14F244C8'
            'shime20.png' = 'D825C2CAFAEBD50BF7133659BC281A4F8E98A09C05BE1F29DCBAB2EA5235B0B8'
        }
    }
}

$pet = $characters[$Character]
$sourceUrl = 'https://raw.githubusercontent.com/ngoc-thu/shimeji/283462919bd55cf5a53ddfebd775436e1cd3e4b7/characters/' + $pet.folder
$destination = Join-Path (Join-Path $PSScriptRoot 'pets') $Character.ToLowerInvariant()
$frames = $pet.frames
$sampleStep = $pet.sampleStep
$frameWidth = $pet.dimensions.Width
$frameHeight = $pet.dimensions.Height
if ($SourceFolder) { $SourceFolder = (Resolve-Path -LiteralPath $SourceFolder).Path }
$sheet = [Drawing.Bitmap]::new(4 * $frameWidth, $frameHeight, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
$frameIndex = 0
try {
    foreach ($filename in $frames.Keys) {
        $data = if ($SourceFolder) {
            [IO.File]::ReadAllBytes((Join-Path $SourceFolder $filename))
        } else {
            $client = [Net.WebClient]::new()
            try { $client.DownloadData("$sourceUrl/$filename") } finally { $client.Dispose() }
        }
        $stream = [IO.MemoryStream]::new([byte[]]$data)
        try {
            if ((Get-FileHash -InputStream $stream -Algorithm SHA256).Hash -ne $frames[$filename]) {
                throw "Unexpected SHA-256 for $filename."
            }
            $stream.Position = 0
            $image = [Drawing.Bitmap]::new($stream)
            try {
                $left = $image.Width
                $right = -1
                $top = $image.Height
                $bottom = -1
                for ($y = 0; $y -lt $image.Height; $y++) {
                    for ($x = 0; $x -lt $image.Width; $x++) {
                        if ($image.GetPixel($x, $y).A -le 127) { continue }
                        $left = [Math]::Min($left, $x)
                        $right = [Math]::Max($right, $x)
                        $top = [Math]::Min($top, $y)
                        $bottom = [Math]::Max($bottom, $y)
                    }
                }
                if ($right -lt $left) { throw "Empty frame: $filename." }
                $width = [int][Math]::Ceiling(($right - $left + 1) / $sampleStep)
                $height = [int][Math]::Ceiling(($bottom - $top + 1) / $sampleStep)
                if ($width -gt $frameWidth -or $height -gt $frameHeight) { throw "Frame does not fit: $filename." }
                $offsetX = $frameIndex * $frameWidth + [int][Math]::Floor(($frameWidth - $width) / 2)
                $offsetY = $frameHeight - $height
                $sourceRect = [Drawing.Rectangle]::new($left, $top, $right - $left + 1, $bottom - $top + 1)
                $crop = $image.Clone($sourceRect, [Drawing.Imaging.PixelFormat]::Format32bppArgb)
                $graphics = [Drawing.Graphics]::FromImage($sheet)
                try {
                    $crop.RotateFlip([Drawing.RotateFlipType]::RotateNoneFlipX)
                    $graphics.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                    $graphics.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::Half
                    $graphics.DrawImage($crop, [Drawing.Rectangle]::new($offsetX, $offsetY, $width, $height),
                        0, 0, $crop.Width, $crop.Height, [Drawing.GraphicsUnit]::Pixel)
                } finally { $graphics.Dispose(); $crop.Dispose() }
            } finally { $image.Dispose() }
        } finally { $stream.Dispose() }
        $frameIndex++
    }

    if ($Character -eq 'xiao') {
        # Use a small palette and opaque pixels for crisp edges at the terminal's 2x scale.
        $palette = @(
            '#17232e', '#263345', '#354457', '#405d72', '#5f778a',
            '#203d40', '#285654', '#387573', '#55a7a0', '#8ed2bc',
            '#40334f', '#574267', '#78568e', '#ad86bc', '#c7bce0',
            '#8d614d', '#ca936d', '#f2bd98', '#f9ddb9', '#f4efdf', '#e3aa50'
        ) | ForEach-Object { [Drawing.ColorTranslator]::FromHtml($_) }
        for ($y = 0; $y -lt $sheet.Height; $y++) {
            for ($x = 0; $x -lt $sheet.Width; $x++) {
                $color = $sheet.GetPixel($x, $y)
                $best = [Drawing.Color]::Transparent
                if ($color.A -ge 128) {
                    $distance = [int]::MaxValue
                    foreach ($candidate in $palette) {
                        $red = [int]$color.R - $candidate.R
                        $green = [int]$color.G - $candidate.G
                        $blue = [int]$color.B - $candidate.B
                        $colorDistance = $red * $red + $green * $green + $blue * $blue
                        if ($colorDistance -lt $distance) {
                            $best = $candidate
                            $distance = $colorDistance
                        }
                    }
                }
                $sheet.SetPixel($x, $y, $best)
            }
        }
    }

    $sleepColor = [Drawing.Color]::FromArgb(255, 188, 170, 239)
    $z = @('###', '..#', '.#.', '#..', '###')
    $sleepX = 3 * $frameWidth + [int][Math]::Floor($frameWidth * 0.65)
    $sleepY = if ($Character -eq 'xiao') { 5 } else { [int][Math]::Floor($frameHeight * 0.25) }
    $zScale = if ($Character -eq 'xiao') { 1 } else { 2 }
    for ($y = 0; $y -lt $z.Count; $y++) {
        for ($x = 0; $x -lt 3; $x++) {
            if ($z[$y][$x] -ne '#') { continue }
            for ($dy = 0; $dy -lt $zScale; $dy++) {
                for ($dx = 0; $dx -lt $zScale; $dx++) {
                    $sheet.SetPixel($sleepX + $x * $zScale + $dx, $sleepY + $y * $zScale + $dy, $sleepColor)
                }
            }
        }
    }

    $null = New-Item -ItemType Directory -Path $destination -Force
    $sheet.Save((Join-Path $destination 'sprites.png'), [Drawing.Imaging.ImageFormat]::Png)
    $metadata = @{ name = $pet.name; guid = $pet.guid }
    $json = $metadata | ConvertTo-Json
    [IO.File]::WriteAllText((Join-Path $destination 'pet.json'), $json, [Text.UTF8Encoding]::new($false))
} finally { $sheet.Dispose() }

Write-Output "$($pet.name) imported. Run .\chibi.cmd --install and restart Windows Terminal."
