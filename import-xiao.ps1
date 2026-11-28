param([string]$SourceFolder)

& (Join-Path $PSScriptRoot 'import-shimeji.ps1') -Character xiao -SourceFolder $SourceFolder
