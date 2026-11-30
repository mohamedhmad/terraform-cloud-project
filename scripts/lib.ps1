# Fonctions communes : journalisation, captures d'ecran, rendu texte -> image
$ErrorActionPreference = "Continue"
$Root     = Split-Path -Parent $PSScriptRoot
$Docs     = Join-Path $Root "docs"
$Tests    = Join-Path $Docs "tests"
$Captures = Join-Path $Docs "captures"
$StateFile = Join-Path $Root "scripts\.run-state.json"
New-Item -ItemType Directory -Force -Path $Tests, $Captures | Out-Null

Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type @"
using System; using System.Runtime.InteropServices;
public class DpiHelper { [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }
"@ -ErrorAction SilentlyContinue
[DpiHelper]::SetProcessDPIAware() | Out-Null

function Write-Step($msg) { Write-Host ""; Write-Host "==== $msg ====" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "[OK] $msg" -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "[!] $msg" -ForegroundColor Yellow }

function Refresh-Path {
  $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}

function Get-RunState {
  if (Test-Path $StateFile) { return Get-Content $StateFile -Raw | ConvertFrom-Json }
  return [pscustomobject]@{}
}
function Set-RunState($key, $value) {
  $s = Get-RunState
  $s | Add-Member -NotePropertyName $key -NotePropertyValue $value -Force
  $s | ConvertTo-Json | Set-Content $StateFile -Encoding UTF8
}

# Capture de l'ecran principal
function Save-Screen([string]$name) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $path = Join-Path $Captures "$name.png"
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose()
  Write-Ok "Capture : docs\captures\$name.png"
}

# Ouvre une URL dans le navigateur par defaut, attend, capture
function Capture-Url([string]$url, [string]$name, [int]$wait = 15) {
  Start-Process $url
  Start-Sleep -Seconds $wait
  Save-Screen $name
}

# Rend un texte (sortie de commande) en image facon terminal
function Save-TextImage([string]$text, [string]$name, [string]$title = "") {
  $lines = $text -split "`r?`n"
  if ($lines.Count -gt 70) { $lines = $lines[0..34] + @("   [...]") + $lines[($lines.Count - 34)..($lines.Count - 1)] }
  $lines = $lines | ForEach-Object { if ($_.Length -gt 150) { $_.Substring(0, 147) + "..." } else { $_ } }
  if ($title) { $lines = @("PS> $title", "") + $lines }
  $font = New-Object System.Drawing.Font("Consolas", 13)
  $tmp = New-Object System.Drawing.Bitmap 10, 10
  $gt = [System.Drawing.Graphics]::FromImage($tmp)
  $w = 600
  foreach ($l in $lines) { $sz = $gt.MeasureString($l, $font); if ($sz.Width -gt $w) { $w = [int]$sz.Width } }
  $lh = [int]($font.GetHeight($gt) + 2)
  $h = $lh * $lines.Count + 30
  $bmp = New-Object System.Drawing.Bitmap ($w + 40), $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::ClearTypeGridFit
  $g.Clear([System.Drawing.Color]::FromArgb(12, 12, 12))
  $y = 15
  foreach ($l in $lines) {
    $color = [System.Drawing.Color]::FromArgb(204, 204, 204)
    if ($l -match "^PS>") { $color = [System.Drawing.Color]::FromArgb(97, 214, 214) }
    elseif ($l -match "Success|OK|Healthy|healthy|InService|200|False|No changes|Destroy complete|Apply complete") { $color = [System.Drawing.Color]::FromArgb(22, 198, 12) }
    elseif ($l -match "Error|ERREUR|unhealthy|refus") { $color = [System.Drawing.Color]::FromArgb(231, 72, 86) }
    $brush = New-Object System.Drawing.SolidBrush $color
    $g.DrawString($l, $font, $brush, 20, $y)
    $brush.Dispose()
    $y += $lh
  }
  $path = Join-Path $Captures "$name.png"
  $bmp.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $bmp.Dispose(); $gt.Dispose(); $tmp.Dispose()
  Write-Ok "Capture : docs\captures\$name.png"
}

# Execute une commande, enregistre la sortie en .txt et en image
function Run-Logged([string]$name, [string]$display, [scriptblock]$cmd) {
  $out = & $cmd 2>&1 | Out-String
  $code = $LASTEXITCODE
  Set-Content -Path (Join-Path $Tests "$name.txt") -Value ("PS> $display`r`n`r`n" + $out + "`r`n(exit code: $code)") -Encoding UTF8
  Save-TextImage ($out + "`n(exit code: $code)") $name $display
  Write-Host $out
  return $code
}

function Confirm-Yes([string]$question) {
  $a = Read-Host "$question (taper oui pour continuer)"
  return ($a -eq "oui")
}
