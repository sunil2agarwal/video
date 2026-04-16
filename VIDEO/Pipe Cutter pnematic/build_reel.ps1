$ErrorActionPreference = 'Stop'

$ffmpeg = "C:\Users\Sunil Agarwal\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-8.1-full_build\bin\ffmpeg.exe"
$projectDir = "d:\OneDrive\Bot\VIDEO\Pipe Cutter pnematic"

$in1 = Join-Path $projectDir "WhatsApp Video 2025-04-01 at 18.10.01.mp4"
$in2 = Join-Path $projectDir "WhatsApp Video 2025-04-01 at 18.10.06.mp4"
$in3 = Join-Path $projectDir "WhatsApp Video 2025-04-22 at 15.48.29.mp4"
$bgMusic = "d:\OneDrive\Bot\VIDEO\bg_music.mp3"
$out = Join-Path $projectDir "PipeCutter_Reel_Swastik_v4_withMusic.mp4"

# Timeline map (from frame inspection):
# Clip1: 0-3s  = control panel / machine intro
# Clip2: 1-10s = full machine wide shot + blade close-up (9s)
# Clip3: 8-38s = pipe loading -> CUTTING IN ACTION (sparks+coolant) -> cut result (30s)
# Total: 3 + 9 + 30 = 42s  |  End card: t=39-42s

$filter = @"
[0:v]trim=start=0:end=3,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg0];
[0:v]trim=start=0:end=3,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=decrease[fg0];
[bg0][fg0]overlay=(W-w)/2:(H-h)/2[v0];
[0:a]atrim=start=0:end=3,asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo[a0];

[1:v]trim=start=1:end=10,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg1];
[1:v]trim=start=1:end=10,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=decrease[fg1];
[bg1][fg1]overlay=(W-w)/2:(H-h)/2[v1];
[1:a]atrim=start=1:end=10,asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo[a1];

[2:v]trim=start=8:end=38,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,boxblur=20[bg2];
[2:v]trim=start=8:end=38,setpts=PTS-STARTPTS,scale=1080:1920:force_original_aspect_ratio=decrease[fg2];
[bg2][fg2]overlay=(W-w)/2:(H-h)/2[v2];
[2:a]atrim=start=8:end=38,asetpts=PTS-STARTPTS,aformat=sample_rates=48000:channel_layouts=stereo[a2];

[v0][a0][v1][a1][v2][a2]concat=n=3:v=1:a=1[cv][ca];
[ca]volume=0.7[main_a];
[3:a]aloop=loop=-1:size=2e+09,atrim=0:42,asetpts=PTS-STARTPTS,volume=0.3[bg_a];
[main_a][bg_a]amix=inputs=2:duration=first[aout];

[cv]drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Swastik Machinery Copn':x=80:y=250:fontsize=52:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85,
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Call WhatsApp 95151 55356':x=80:y=315:fontsize=58:fontcolor=yellow:shadowx=2:shadowy=2:shadowcolor=black@0.90,
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='PIPE CUTTING FAST AND CLEAN':x=(w-text_w)/2:y=470:fontsize=64:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,0,2)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='MC-315B Pneumatic Cutter':x=(w-text_w)/2:y=560:fontsize=48:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,3,9)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Pipe loaded - ready to cut':x=(w-text_w)/2:y=560:fontsize=48:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,12,18)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Cutting in action':x=(w-text_w)/2:y=560:fontsize=64:fontcolor=yellow:shadowx=2:shadowy=2:shadowcolor=black@0.90:enable='between(t,24,32)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Clean cut - every time':x=(w-text_w)/2:y=560:fontsize=48:fontcolor=white:shadowx=2:shadowy=2:shadowcolor=black@0.85:enable='between(t,32,38)',
 drawbox=x=0:y=0:w=iw:h=ih:color=black@0.40:t=fill:enable='between(t,39,42)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Swastik Machinery Copn':x=(w-text_w)/2:y=760:fontsize=72:fontcolor=white:enable='between(t,39,42)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Call WhatsApp 95151 55356':x=(w-text_w)/2:y=860:fontsize=64:fontcolor=yellow:enable='between(t,39,42)',
 drawtext=fontfile='C\:/Windows/Fonts/arialbd.ttf':text='Enquire Now':x=(w-text_w)/2:y=960:fontsize=62:fontcolor=white:enable='between(t,39,42)'[vout]
"@

& $ffmpeg -y -i $in1 -i $in2 -i $in3 -i $bgMusic -filter_complex $filter -map "[vout]" -map "[aout]" -r 30 -c:v libx264 -preset medium -crf 20 -pix_fmt yuv420p -c:a aac -b:a 160k -movflags +faststart $out

if ($LASTEXITCODE -ne 0) {
	throw "ffmpeg render failed with exit code $LASTEXITCODE"
}

Write-Host "Rendered: $out"
