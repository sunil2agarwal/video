param(
    [Parameter(Mandatory = $false)]
    [string]$VideoPath,

    [Parameter(Mandatory = $false)]
    [string]$ProductName,

    [Parameter(Mandatory = $false)]
    [string]$ShopName,

    [Parameter(Mandatory = $false)]
    [string]$PhoneNumber,

    [Parameter(Mandatory = $false)]
    [string]$Caption,

    [Parameter(Mandatory = $false)]
    [string]$Hashtags,

    [Parameter(Mandatory = $false)]
    [string]$AccountLabel = "default",

    [Parameter(Mandatory = $false)]
    [string]$ProjectRoot = "d:\OneDrive\Bot\VIDEO",

    [Parameter(Mandatory = $false)]
    [string]$ProfileDir,

    [Parameter(Mandatory = $false)]
    [string]$StateFilePath,

    [switch]$SetupLogin,
    [switch]$DryRun,
    [switch]$Force
)

$ErrorActionPreference = 'Stop'

function Get-NormalizedPath {
    param([string]$Value)

    if ([string]::IsNullOrWhiteSpace($Value)) {
        return ""
    }

    return [System.IO.Path]::GetFullPath($Value).ToLowerInvariant()
}

function Read-StateFile {
    param([string]$Path)

    if (-not (Test-Path $Path)) {
        return @{}
    }

    $raw = Get-Content -Path $Path -Raw
    if ([string]::IsNullOrWhiteSpace($raw)) {
        return @{}
    }

    $parsed = $raw | ConvertFrom-Json -AsHashtable
    if ($null -eq $parsed) {
        return @{}
    }

    return $parsed
}

function Save-StateFile {
    param(
        [string]$Path,
        [hashtable]$State
    )

    $State | ConvertTo-Json -Depth 6 | Set-Content -Path $Path -Encoding UTF8
}

function New-StatusResult {
    param(
        [string]$Status,
        [string]$Message,
        [string]$Video
    )

    return [PSCustomObject]@{
        status = $Status
        message = $Message
        videoPath = $Video
        timestamp = (Get-Date).ToString('s')
    }
}

function Expand-EscapedNewlines {
    param([string]$Value)

    if ([string]::IsNullOrWhiteSpace($Value)) {
        return ""
    }

    return $Value.Replace('`r`n', [Environment]::NewLine).Replace('`n', [Environment]::NewLine).Trim()
}

if ([string]::IsNullOrWhiteSpace($ProfileDir)) {
    $ProfileDir = Join-Path $ProjectRoot ".instagram-session"
}

if ([string]::IsNullOrWhiteSpace($StateFilePath)) {
    $StateFilePath = Join-Path $ProjectRoot ".instagram-post-state.json"
}

$nodeScript = Join-Path $ProjectRoot "scripts\instagram_post.js"

if (-not (Test-Path $nodeScript)) {
    throw "Instagram automation script not found: $nodeScript"
}

if ($SetupLogin) {
    & node $nodeScript --mode setup-login --profileDir $ProfileDir
    exit $LASTEXITCODE
}

if ([string]::IsNullOrWhiteSpace($VideoPath)) {
    throw "VideoPath is required unless -SetupLogin is used."
}

$resolvedVideoPath = [System.IO.Path]::GetFullPath($VideoPath)
if (-not (Test-Path $resolvedVideoPath)) {
    throw "Video file not found: $resolvedVideoPath"
}

$state = Read-StateFile -Path $StateFilePath
$stateKey = "{0}|{1}" -f (Get-NormalizedPath -Value $resolvedVideoPath), $AccountLabel.Trim().ToLowerInvariant()
$Caption = Expand-EscapedNewlines -Value $Caption
$Hashtags = Expand-EscapedNewlines -Value $Hashtags

if (-not $Force -and $state.ContainsKey($stateKey)) {
    $existing = $state[$stateKey]
    if ($existing.status -eq 'posted') {
        $result = New-StatusResult -Status 'skipped' -Message "Already posted to Instagram for account '$AccountLabel'." -Video $resolvedVideoPath
        $result | ConvertTo-Json -Depth 5
        exit 0
    }
}

$hashtagsValue = $Hashtags
if ([string]::IsNullOrWhiteSpace($hashtagsValue)) {
    $hashtagsValue = '#pipecutter #pneumaticmachine #industrialmachine #manufacturing #swastikmachinery #reels'
}

$arguments = @(
    $nodeScript,
    '--mode', 'post',
    '--profileDir', $ProfileDir,
    '--videoPath', $resolvedVideoPath,
    '--productName', $ProductName,
    '--shopName', $ShopName,
    '--phoneNumber', $PhoneNumber,
    '--hashtags', $hashtagsValue
)

if (-not [string]::IsNullOrWhiteSpace($Caption)) {
    $arguments += @('--caption', $Caption)
}

if ($DryRun) {
    $captionPreview = if ([string]::IsNullOrWhiteSpace($Caption)) {
        "$ProductName machine in action.`nFast operation, clean output, and reliable performance for production work.`n`nFor enquiry and orders: $ShopName`nWhatsApp $PhoneNumber`n`n$hashtagsValue"
    } else {
        if ([string]::IsNullOrWhiteSpace($hashtagsValue)) { $Caption } else { "$Caption`n`n$hashtagsValue" }
    }

    $result = [PSCustomObject]@{
        status = 'dry-run'
        videoPath = $resolvedVideoPath
        caption = $captionPreview
        profileDir = $ProfileDir
        accountLabel = $AccountLabel
    }
    $result | ConvertTo-Json -Depth 5
    exit 0
}

$nodeOutput = & node @arguments 2>&1
$exitCode = $LASTEXITCODE
$joinedOutput = ($nodeOutput | ForEach-Object { $_.ToString() }) -join [Environment]::NewLine

if ($exitCode -ne 0) {
    $result = New-StatusResult -Status 'failed' -Message $joinedOutput -Video $resolvedVideoPath
    $result | ConvertTo-Json -Depth 5
    exit $exitCode
}

$state[$stateKey] = @{
    status = 'posted'
    postedAt = (Get-Date).ToString('s')
    accountLabel = $AccountLabel
    videoPath = $resolvedVideoPath
}
Save-StateFile -Path $StateFilePath -State $state

$result = New-StatusResult -Status 'posted' -Message 'Instagram reel upload completed.' -Video $resolvedVideoPath
$result | ConvertTo-Json -Depth 5
