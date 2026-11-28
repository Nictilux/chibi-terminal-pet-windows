$ErrorActionPreference = 'Stop'
$source = $PSScriptRoot
$fragmentFolder = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\ChibiTerminalPet'
$fragment = Join-Path $fragmentFolder 'chibi.json'

$petsFolder = Join-Path $source 'pets'
$pets = @(if (Test-Path -LiteralPath $petsFolder -PathType Container) {
    foreach ($folder in Get-ChildItem -LiteralPath $petsFolder -Directory) {
        $metadataPath = Join-Path $folder.FullName 'pet.json'
        $sprite = Join-Path $folder.FullName 'sprites.png'
        if (-not (Test-Path -LiteralPath $metadataPath -PathType Leaf) -or
            -not (Test-Path -LiteralPath $sprite -PathType Leaf)) { continue }
        $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
        [pscustomobject]@{
            Id = $folder.Name
            Name = $metadata.name
            Guid = ([guid]$metadata.guid).ToString('B')
            Sprite = $sprite
        }
    }
})
$importHint = 'No characters found. Import Xiao or Venti with import-shimeji.ps1 first (see README.md).'

if ($args.Count -eq 1) {
    switch ($args[0]) {
        '--help' {
            Write-Output 'chibi [--list | --pet ID | --install | --uninstall]'
            return
        }
        '--list' {
            if ($pets.Count -eq 0) { Write-Output $importHint }
            $pets | ForEach-Object { Write-Output ('{0,-16} {1}' -f $_.Id, $_.Name) }
            return
        }
        '--install' {
            if ($pets.Count -eq 0) { throw $importHint }
            $powerShell = Get-Command pwsh.exe -CommandType Application -ErrorAction SilentlyContinue |
                Select-Object -First 1
            $shellPath = if ($powerShell) { $powerShell.Source } else { 'powershell.exe' }
            $null = New-Item -ItemType Directory -Force -Path $fragmentFolder
            Copy-Item -LiteralPath (Join-Path $source 'chibi.hlsl') -Destination $fragmentFolder -Force
            $profiles = foreach ($pet in $pets) {
                $filename = $pet.Id + '.png'
                Copy-Item -LiteralPath $pet.Sprite -Destination (Join-Path $fragmentFolder $filename) -Force
                @{
                    guid = $pet.Guid
                    name = 'Chibi - ' + $pet.Name
                    commandline = '"' + $shellPath + '"'
                    padding = '8, 8, 8, 72'
                    background = '#211928'
                    foreground = '#F9E9F6'
                    cursorColor = '#FF98C8'
                    closeOnExit = 'always'
                    'experimental.pixelShaderPath' = 'chibi.hlsl'
                    'experimental.pixelShaderImagePath' = $filename
                }
            }
            $json = @{ profiles = @($profiles) } | ConvertTo-Json -Depth 4
            [IO.File]::WriteAllText($fragment, $json, [Text.UTF8Encoding]::new($false))
            Write-Output 'Chibi profiles installed. Restart Windows Terminal to load them.'
            return
        }
        '--uninstall' {
            foreach ($name in (@('chibi.json', 'chibi.hlsl') + @($pets | ForEach-Object { $_.Id + '.png' }))) {
                $path = Join-Path $fragmentFolder $name
                if (Test-Path -LiteralPath $path -PathType Leaf) { Remove-Item -LiteralPath $path }
            }
            Write-Output 'Chibi profiles removed. Restart Windows Terminal to refresh its profile list.'
            return
        }
    }
}

if ($args.Count -eq 2 -and $args[0] -eq '--pet') {
    $selected = $pets | Where-Object Id -eq $args[1] | Select-Object -First 1
    if (-not $selected) { throw "Unknown pet '$($args[1])'. Use --list." }
} elseif ($args.Count -eq 0) {
    if ($pets.Count -eq 0) { throw $importHint }
    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) {
        throw 'The selector needs an interactive console. Use --list or --pet ID.'
    }
    $index = 0
    Write-Host 'Chibi  |  Up/Down: choose  Enter: open  Esc: cancel' -ForegroundColor Magenta
    foreach ($pet in $pets) {
        $label = '    ' + $pet.Name + ' (' + $pet.Id + ')'
        Write-Host $label.Substring(0, [Math]::Min($label.Length, [Console]::WindowWidth - 1))
    }
    $previewHeight = 0
    $showPreview = $env:WT_SESSION -and [Console]::WindowHeight -ge ($pets.Count + 9) -and
        [Console]::WindowWidth -ge 20
    if ($showPreview) {
        Add-Type -AssemblyName System.Drawing
        $previewHeight = 6
        1..$previewHeight | ForEach-Object { [Console]::WriteLine() }
    }
    $afterMenu = [Console]::CursorTop
    $previewRow = $afterMenu - $previewHeight
    $row = $previewRow - $pets.Count
    $previousIndex = -1
    do {
        for ($i = 0; $i -lt $pets.Count; $i++) {
            [Console]::SetCursorPosition(0, $row + $i)
            $marker = if ($i -eq $index) { ' >' } else { '  ' }
            [Console]::Write($marker)
        }
        if ($showPreview -and $index -ne $previousIndex) {
            $escape = [char]27
            $sprite = [Drawing.Bitmap]::new($pets[$index].Sprite)
            try {
                $frameWidth = [int]($sprite.Width / 4)
                for ($y = 0; $y -lt 6; $y++) {
                    [Console]::SetCursorPosition(4, $previewRow + $y)
                    $topRow = [int][Math]::Floor(2 * $y * $sprite.Height / 12)
                    $bottomRow = [int][Math]::Floor((2 * $y + 1) * $sprite.Height / 12)
                    for ($x = 0; $x -lt 10; $x++) {
                        $column = 2 * $frameWidth + [int][Math]::Floor($x * $frameWidth / 10)
                        $top = $sprite.GetPixel($column, $topRow)
                        $bottom = $sprite.GetPixel($column, $bottomRow)
                        $fg = if ($top.A) { "38;2;$($top.R);$($top.G);$($top.B)" } else { '39' }
                        $bg = if ($bottom.A) { "48;2;$($bottom.R);$($bottom.G);$($bottom.B)" } else { '49' }
                        $glyph = if ($top.A) { [char]0x2580 }
                            elseif ($bottom.A) { $fg = $bg -replace '^48', '38'; $bg = '49'; [char]0x2584 }
                            else { ' ' }
                        [Console]::Write("$escape[$fg;${bg}m$glyph")
                    }
                    [Console]::Write("$escape[0m")
                }
            } finally {
                $sprite.Dispose()
            }
        }
        $previousIndex = $index
        [Console]::SetCursorPosition(0, $afterMenu)
        $key = [Console]::ReadKey($true).Key
        switch ($key) {
            Escape { return }
            UpArrow { $index = ($index + $pets.Count - 1) % $pets.Count }
            DownArrow { $index = ($index + 1) % $pets.Count }
        }
    } until ($key -eq 'Enter')
    $selected = $pets[$index]
} else {
    throw 'Usage: chibi [--list | --pet ID | --install | --uninstall]'
}

if (-not (Test-Path -LiteralPath $fragment -PathType Leaf)) {
    throw 'Run chibi --install and restart Windows Terminal first.'
}
$terminal = Get-Command wt.exe -CommandType Application -ErrorAction Stop
Start-Process -FilePath $terminal.Source -ArgumentList '-w', '0', 'new-tab', '-p', $selected.Guid
