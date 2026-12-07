<#
.SYNOPSIS
    Extract the icon of an application to PNG and ICO files.

.DESCRIPTION
    Accepts a full path to an executable, or a command name that is resolved
    with Get-Command. The icon is written as <name>.png and <name>.ico.

.PARAMETER Application
    Full path to the application, or a command name such as 'wsl'.

.PARAMETER Output
    Directory to write the icon files to. Defaults to the current directory.

.EXAMPLE
    .\Get-AppIcon.ps1 'C:\Program Files\WSL\wsl.exe'

.EXAMPLE
    .\Get-AppIcon.ps1 wsl -Output C:\Temp\icons
#>
param(
    [Parameter(Mandatory, Position = 0)]
    [string]$Application,

    [string]$Output = (Get-Location).Path
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

# Resolve the application to a file path
if (Test-Path -LiteralPath $Application -PathType Leaf) {
    $path = (Resolve-Path -LiteralPath $Application).Path
}
else {
    $cmd = Get-Command -Name $Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $cmd) {
        throw "Application not found: '$Application'"
    }
    $path = if ($cmd.Source) { $cmd.Source } else { $cmd.Path }
    if (-not $path -or -not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Command '$Application' does not resolve to a file (found: '$($cmd.CommandType)')"
    }
}

# Create the output directory if needed
if (-not (Test-Path -LiteralPath $Output -PathType Container)) {
    New-Item -ItemType Directory -Path $Output -Force | Out-Null
}
$Output = (Resolve-Path -LiteralPath $Output).Path

$name    = [System.IO.Path]::GetFileNameWithoutExtension($path)
$pngPath = Join-Path $Output "$name.png"
$icoPath = Join-Path $Output "$name.ico"

$icon = [System.Drawing.Icon]::ExtractAssociatedIcon($path)
if (-not $icon) {
    throw "No icon found in '$path'"
}

try {
    $icon.ToBitmap().Save($pngPath, [System.Drawing.Imaging.ImageFormat]::Png)

    $fs = [System.IO.File]::Open($icoPath, [System.IO.FileMode]::Create)
    try { $icon.Save($fs) } finally { $fs.Close() }
}
finally {
    $icon.Dispose()
}

Write-Host "Source: $path"
Write-Host "PNG:    $pngPath"
Write-Host "ICO:    $icoPath"
