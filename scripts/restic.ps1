# Load local configuration and forward native Restic arguments.
$ErrorActionPreference = 'Stop'
$resticArgs = @($args)
$envFile = Join-Path (Split-Path -Parent $PSScriptRoot) '.env'

if (-not (Test-Path -LiteralPath $envFile -PathType Leaf)) {
    throw 'Missing .env. Copy .env.example to .env and configure the local client.'
}

$config = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
    if ($line -match '^\s*(#.*)?$') { continue }
    if ($line -notmatch '^\s*([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
        throw 'Invalid .env line. Use KEY=value without quotes.'
    }
    $config[$matches[1]] = $matches[2]
}

foreach ($key in @('CLOUDFLARE_ACCOUNT_ID', 'R2_BUCKET_NAME', 'AWS_ACCESS_KEY_ID', 'AWS_SECRET_ACCESS_KEY', 'RESTIC_PASSWORD')) {
    if ([string]::IsNullOrWhiteSpace($config[$key])) {
        throw "Missing $key in .env"
    }
}

if ($config['CLOUDFLARE_ACCOUNT_ID'] -notmatch '^[a-fA-F0-9]{32}$') {
    throw 'Invalid CLOUDFLARE_ACCOUNT_ID'
}
if ($config['R2_BUCKET_NAME'] -notmatch '^[a-z0-9][a-z0-9-]{1,61}[a-z0-9]$') {
    throw 'Invalid R2_BUCKET_NAME'
}
$jurisdiction = $config['R2_JURISDICTION']
$suffix = switch ($jurisdiction) {
    ''        { '' }
    'default' { '' }
    'eu'      { '.eu' }
    default   { throw 'Unsupported R2_JURISDICTION. Use default or eu.' }
}

$endpoint = "https://$($config['CLOUDFLARE_ACCOUNT_ID'])$suffix.r2.cloudflarestorage.com"
$region = $config['AWS_DEFAULT_REGION']
if ([string]::IsNullOrWhiteSpace($region)) { $region = 'auto' }

$clientEnv = @{
    AWS_ACCESS_KEY_ID = $config['AWS_ACCESS_KEY_ID']
    AWS_SECRET_ACCESS_KEY = $config['AWS_SECRET_ACCESS_KEY']
    AWS_DEFAULT_REGION = $region
    RESTIC_PASSWORD = $config['RESTIC_PASSWORD']
    RESTIC_REPOSITORY = "s3:$endpoint/$($config['R2_BUCKET_NAME'])"
    S3_ENDPOINT = $endpoint
}

$command = Get-Command restic.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $command) {
    $link = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links\restic.exe'
    if (Test-Path -LiteralPath $link -PathType Leaf) {
        $executable = $link
    } else {
        throw 'Restic not found. Install Restic and make restic.exe available on PATH.'
    }
} else {
    $executable = $command.Source
}

# Restore the calling session's environment even if Restic fails.
$previous = @{}
$exitCode = 1
try {
    foreach ($key in $clientEnv.Keys) {
        $previous[$key] = [Environment]::GetEnvironmentVariable($key, 'Process')
        [Environment]::SetEnvironmentVariable($key, $clientEnv[$key], 'Process')
    }
    & $executable @resticArgs
    $exitCode = $LASTEXITCODE
} finally {
    foreach ($key in $previous.Keys) {
        [Environment]::SetEnvironmentVariable($key, $previous[$key], 'Process')
    }
}
exit $exitCode
