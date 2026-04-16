param(
    [Parameter(Mandatory = $true)]
    [string]$Product,

    [string]$VideoFile = "",

    [int]$IntervalSeconds = 2,

    [int]$ScaleWidth = 720
)

$ErrorActionPreference = 'Stop'

$ffmpeg = "C:\Users\Sunil Agarwal\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-8.1-full_build\bin\ffmpeg.exe"
$projectRoot = "d:\OneDrive\Bot\VIDEO"

if ($IntervalSeconds -lt 1) {
    throw "IntervalSeconds must be >= 1"
}

$productFolder = Get-ChildItem -Path $projectRoot -Directory |
    Where-Object { $_.Name -like "*$Product*" } |
    Select-Object -First 1

if (-not $productFolder) {
    throw "Product folder not found. Tried pattern: *$Product*"
}

$mp4Files = @(Get-ChildItem -Path $productFolder.FullName -File -Filter "*.mp4" |
    Where-Object { $_.Name -notlike "*_Reel_*" })

if ($mp4Files.Count -eq 0) {
    throw "No mp4 files found in: $($productFolder.FullName)"
}

$targetVideo = $null
if (-not [string]::IsNullOrWhiteSpace($VideoFile)) {
    $targetVideo = $mp4Files | Where-Object { $_.Name -ieq $VideoFile.Trim() } | Select-Object -First 1
    if (-not $targetVideo) {
        throw "Video file '$VideoFile' not found in folder: $($productFolder.FullName)"
    }
}

if (-not $targetVideo) {
    # Use longest clip by default because it is usually the main action clip.
    $targetVideo = $mp4Files | Sort-Object Length -Descending | Select-Object -First 1
}

$outputDir = Join-Path $productFolder.FullName "action_frames"
if (Test-Path $outputDir) {
    Remove-Item -Path (Join-Path $outputDir "*.jpg") -Force -ErrorAction SilentlyContinue
} else {
    New-Item -Path $outputDir -ItemType Directory | Out-Null
}

$vf = "fps=1/$IntervalSeconds,scale=${ScaleWidth}:-1:flags=lanczos"
$outPattern = Join-Path $outputDir "frame_%04d.jpg"

Write-Host "Product folder : $($productFolder.FullName)" -ForegroundColor Cyan
Write-Host "Target video   : $($targetVideo.Name)" -ForegroundColor Cyan
Write-Host "Frame interval : ${IntervalSeconds}s" -ForegroundColor Cyan
Write-Host "Output folder  : $outputDir`n" -ForegroundColor Cyan

& $ffmpeg -y -i $targetVideo.FullName -vf $vf -q:v 2 $outPattern

if ($LASTEXITCODE -ne 0) {
    throw "Frame extraction failed with exit code $LASTEXITCODE"
}

$frameCount = @(Get-ChildItem -Path $outputDir -File -Filter "frame_*.jpg").Count
Write-Host "Done. Extracted $frameCount preview frames." -ForegroundColor Green
Write-Host "Time mapping: frame_0001 = 0s, frame_0002 = ${IntervalSeconds}s, frame_0003 = $($IntervalSeconds * 2)s ..." -ForegroundColor Green
Write-Host "Use this mapping to choose actionStart/actionEnd for batch_reel_config.csv." -ForegroundColor Green
