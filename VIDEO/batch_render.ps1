$ErrorActionPreference = 'Stop'

$ffmpeg = "C:\Users\Sunil Agarwal\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-8.1-full_build\bin\ffmpeg.exe"
$projectRoot = "d:\OneDrive\Bot\VIDEO"
$configFile = Join-Path $projectRoot "batch_reel_config.csv"
$bgMusic = Join-Path $projectRoot "bg_music.mp3"

function Get-SafeName {
    param([string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return "Unknown" }
    return ($Value.Trim() -replace '[^a-zA-Z0-9 _-]', '' -replace '\s+', '_')
}

function Parse-IntOrDefault {
    param(
        [string]$Value,
        [int]$Fallback
    )

    $parsed = 0
    if ([int]::TryParse($Value, [ref]$parsed)) {
        return $parsed
    }
    return $Fallback
}

function Parse-BoolOrDefault {
    param(
        [string]$Value,
        [bool]$Fallback = $false
    )

    if ([string]::IsNullOrWhiteSpace($Value)) {
        return $Fallback
    }

    $normalized = $Value.Trim().ToLowerInvariant()
    return $normalized -in @('1', 'true', 'yes', 'y')
}

function Get-TrimmedValue {
    param(
        $Value,
        [string]$Fallback = ''
    )

    if ($null -eq $Value) {
        return $Fallback
    }

    $stringValue = [string]$Value
    if ([string]::IsNullOrWhiteSpace($stringValue)) {
        return $Fallback
    }

    return $stringValue.Trim()
}

function Get-Mp4Files {
    param([string]$FolderPath)

    return @(Get-ChildItem -Path $FolderPath -File -Filter "*.mp4" |
        Where-Object { $_.Name -notlike "*_Reel_*" } |
        Sort-Object LastWriteTime)
}

function Select-ClipSet {
    param(
        [string]$FolderPath,
        [string]$ActionVideoName
    )

    $videos = Get-Mp4Files -FolderPath $FolderPath
    if ($videos.Count -eq 0) {
        return $null
    }

    $actionClip = $null
    if (-not [string]::IsNullOrWhiteSpace($ActionVideoName)) {
        $actionClip = $videos | Where-Object { $_.Name -ieq $ActionVideoName.Trim() } | Select-Object -First 1
    }

    if (-not $actionClip) {
        # Fallback: use longest video as action clip.
        $actionClip = $videos | Sort-Object Length -Descending | Select-Object -First 1
    }

    $introPool = @($videos | Where-Object { $_.FullName -ne $actionClip.FullName })

    if ($introPool.Count -ge 2) {
        $clip1 = $introPool[0]
        $clip2 = $introPool[1]
    } elseif ($introPool.Count -eq 1) {
        $clip1 = $introPool[0]
        $clip2 = $actionClip
    } else {
        # Single clip folder: reuse same clip for all timeline slots.
        $clip1 = $actionClip
        $clip2 = $actionClip
    }

    return [PSCustomObject]@{
        Clip1 = $clip1
        Clip2 = $clip2
        Clip3 = $actionClip
    }
}

Write-Host "=== BATCH REEL PROCESSOR ===" -ForegroundColor Cyan
Write-Host "Reading config: $configFile`n" -ForegroundColor Cyan

if (-not (Test-Path $configFile)) {
    Write-Host "ERROR: Config file not found at $configFile" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $bgMusic)) {
    Write-Host "ERROR: Background music file not found at $bgMusic" -ForegroundColor Red
    exit 1
}

$config = @(Import-Csv $configFile)
$processedCount = 0
$failedCount = 0
$postedCount = 0
$postSkippedCount = 0
$postFailedCount = 0
$postScript = Join-Path $projectRoot "post_to_instagram.ps1"

foreach ($row in $config) {
    $productName = $row.productName.Trim()
    $videoFile = $row.videoFile.Trim()
    $actionStart = Parse-IntOrDefault -Value $row.actionStart -Fallback 5
    $actionEnd = Parse-IntOrDefault -Value $row.actionEnd -Fallback 25
    $shopName = $row.shopName.Trim()
    $phoneNumber = $row.phoneNumber.Trim()
    $postEnabled = Parse-BoolOrDefault -Value $row.postEnabled -Fallback $false
    $instagramCaption = Get-TrimmedValue -Value $row.instagramCaption
    $instagramHashtags = Get-TrimmedValue -Value $row.instagramHashtags
    $instagramAccount = Get-TrimmedValue -Value $row.instagramAccount -Fallback 'main'

    if ($actionEnd -le $actionStart) {
        $actionEnd = $actionStart + 15
    }

    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Yellow
    Write-Host "Processing: $productName" -ForegroundColor Yellow
    Write-Host "Action window: ${actionStart}s -> ${actionEnd}s" -ForegroundColor Yellow
    Write-Host "Branding: $shopName | $phoneNumber" -ForegroundColor Yellow
    if ($postEnabled) {
        Write-Host "Instagram: enabled for account '$instagramAccount'" -ForegroundColor Magenta
    }

    $productFolder = Get-ChildItem -Path $projectRoot -Directory |
        Where-Object { $_.Name -like "*$productName*" } |
        Select-Object -First 1

    if (-not $productFolder) {
        Write-Host "  ❌ SKIP: Folder not found for '$productName'" -ForegroundColor Red
        $failedCount++
        continue
    }

    $productDir = $productFolder.FullName
    $clips = Select-ClipSet -FolderPath $productDir -ActionVideoName $videoFile

    if (-not $clips) {
        Write-Host "  ❌ SKIP: No source mp4 files found in folder" -ForegroundColor Red
        $failedCount++
        continue
    }

    $in1 = $clips.Clip1.FullName
    $in2 = $clips.Clip2.FullName
    $in3 = $clips.Clip3.FullName

    Write-Host "  Clips selected:" -ForegroundColor DarkCyan
    Write-Host "    1) $($clips.Clip1.Name)" -ForegroundColor DarkCyan
    Write-Host "    2) $($clips.Clip2.Name)" -ForegroundColor DarkCyan
    Write-Host "    3) $($clips.Clip3.Name) [ACTION]" -ForegroundColor DarkCyan

    $safeProduct = Get-SafeName -Value $productName
    $safeShop = Get-SafeName -Value $shopName
    $outputName = "${safeProduct}_Reel_${safeShop}_v4.mp4"
    $out = Join-Path $productDir $outputName

    $clip1End = 3
    $clip2Start = 1
    $clip2End = 10
    $clip3Start = $actionStart
    $clip3End = $actionEnd

    $totalDuration = $clip1End + ($clip2End - $clip2Start) + ($clip3End - $clip3Start)
    $endCardStart = $totalDuration - 3

    Write-Host "  Timeline: ${clip1End}s + 9s + $($clip3End - $clip3Start)s = ${totalDuration}s" -ForegroundColor Green

    $filter = @"
[0:v]trim=start=0:end=$clip1End,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg0];
[0:v]trim=start=0:end=$clip1End,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=decrease[fg0];
[bg0][fg0]overlay=(W-w)/2:(H-h)/2[v0];
[0:a]atrim=start=0:end=$clip1End,asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo[a0];

[1:v]trim=start=${clip2Start}:end=${clip2End},setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg1];
[1:v]trim=start=${clip2Start}:end=${clip2End},setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=decrease[fg1];
[bg1][fg1]overlay=(W-w)/2:(H-h)/2[v1];
[1:a]atrim=start=${clip2Start}:end=${clip2End},asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo[a1];

[2:v]trim=start=${clip3Start}:end=${clip3End},setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg2];
[2:v]trim=start=${clip3Start}:end=${clip3End},setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=decrease[fg2];
[bg2][fg2]overlay=(W-w)/2:(H-h)/2[v2];
[2:a]atrim=start=${clip3Start}:end=${clip3End},asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo[a2];

[v0][a0][v1][a1][v2][a2]concat=n=3:v=1:a=1[cv][ca];
[ca]volume=0.7[main_a];
[3:a]aloop=loop=-1:size=2e+09,atrim=0:$totalDuration,asetpts=PTS-STARTPTS,volume=0.3[bg_a];
[main_a][bg_a]amix=inputs=2:duration=first[aout];

[cv]drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='$shopName':x=80:y=250:fontsize=52:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85,
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Call WhatsApp $phoneNumber':x=80:y=315:fontsize=58:fontcolor=yellow:shadowx=2:shadowy=2:shadowcolor=black@0.90,
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='FAST AND CLEAN':x=(w-text_w)/2:y=470:fontsize=64:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,0,2)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Premium Quality':x=(w-text_w)/2:y=560:fontsize=48:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,3,9)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Ready to work':x=(w-text_w)/2:y=560:fontsize=48:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,12,18)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='In action':x=(w-text_w)/2:y=560:fontsize=64:fontcolor=yellow:shadowx=2:shadowy=2:shadowcolor=black@0.90:enable='between(t,18,$($totalDuration-4))',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Perfect result':x=(w-text_w)/2:y=560:fontsize=48:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,$($totalDuration-4),$endCardStart)',
 drawbox=x=0:y=0:w=iw:h=ih:color=black@0.40:t=fill:enable='between(t,$endCardStart,$totalDuration)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='$shopName':x=(w-text_w)/2:y=760:fontsize=72:fontcolor=white:enable='between(t,$endCardStart,$totalDuration)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Call WhatsApp $phoneNumber':x=(w-text_w)/2:y=860:fontsize=64:fontcolor=yellow:enable='between(t,$endCardStart,$totalDuration)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Enquire Now':x=(w-text_w)/2:y=960:fontsize=62:fontcolor=white:enable='between(t,$endCardStart,$totalDuration)'[vout]
"@

    Write-Host "  Rendering..." -ForegroundColor Cyan

    try {
        $previousPreference = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        & $ffmpeg -hide_banner -loglevel error -stats -y -i $in1 -i $in2 -i $in3 -i $bgMusic -filter_complex $filter -map "[vout]" -map "[aout]" -r 30 -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart $out
        $ErrorActionPreference = $previousPreference

        if ($LASTEXITCODE -ne 0) {
            Write-Host "  ❌ Render failed: Exit code $LASTEXITCODE" -ForegroundColor Red
            $failedCount++
        } else {
            $fileSize = [math]::Round((Get-Item $out).Length / 1MB, 2)
            Write-Host "  ✅ Done: $outputName ($fileSize MB)" -ForegroundColor Green
            $processedCount++

            if ($postEnabled) {
                if (-not (Test-Path $postScript)) {
                    Write-Host "  ❌ Instagram post script not found: $postScript" -ForegroundColor Red
                    $postFailedCount++
                } else {
                    Write-Host "  Uploading to Instagram..." -ForegroundColor Magenta

                    try {
                        $postResultJson = & $postScript -VideoPath $out -ProductName $productName -ShopName $shopName -PhoneNumber $phoneNumber -Caption $instagramCaption -Hashtags $instagramHashtags -AccountLabel $instagramAccount
                        $postResult = $postResultJson | ConvertFrom-Json

                        switch ($postResult.status) {
                            'posted' {
                                Write-Host "  ✅ Instagram upload completed" -ForegroundColor Green
                                $postedCount++
                            }
                            'skipped' {
                                Write-Host "  ⏭️  Instagram skipped: $($postResult.message)" -ForegroundColor Yellow
                                $postSkippedCount++
                            }
                            default {
                                Write-Host "  ❌ Instagram failed: $($postResult.message)" -ForegroundColor Red
                                $postFailedCount++
                            }
                        }
                    } catch {
                        Write-Host "  ❌ Instagram exception: $_" -ForegroundColor Red
                        $postFailedCount++
                    }
                }
            }
        }
    } catch {
        $ErrorActionPreference = 'Stop'
        Write-Host "  ❌ Exception: $_" -ForegroundColor Red
        $failedCount++
    }
}

Write-Host "`n━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" -ForegroundColor Yellow
Write-Host "BATCH SUMMARY: $processedCount Success | $failedCount Failed" -ForegroundColor Cyan
Write-Host "INSTAGRAM SUMMARY: $postedCount Posted | $postSkippedCount Skipped | $postFailedCount Failed" -ForegroundColor Magenta
Write-Host "=== END ===" -ForegroundColor Cyan
