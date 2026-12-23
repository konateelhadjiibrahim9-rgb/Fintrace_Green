[CmdletBinding()]
param(
    [string]$ServiceAccountPath = 'C:\Users\KONATE\fintrace-green-staging-service-account.json',
    [string]$WebConfigPath = "$env:LOCALAPPDATA\Temp\fintrace-green-staging-web-config.json",
    [string]$JwtSecret = $env:FINTRACE_STAGING_JWT_SECRET,
    [switch]$NoCache
)

$ErrorActionPreference = 'Stop'
$stagingProjectId = 'fintrace-green-staging'
$productionProjectId = 'fintrace-green-pro'
$composeFile = Join-Path $PSScriptRoot '..\docker-compose.staging.yml'
$adminStagingEnvFile = Join-Path $PSScriptRoot '..\admin-panel\.env.staging'

function Require-Value([string]$Name, [string]$Value) {
    if ([string]::IsNullOrWhiteSpace($Value)) {
        throw "$Name est requis pour démarrer la stack staging."
    }
}

if (-not (Test-Path -LiteralPath $composeFile -PathType Leaf)) {
    throw 'docker-compose.staging.yml est introuvable.'
}
if (-not (Test-Path -LiteralPath $ServiceAccountPath -PathType Leaf)) {
    throw "Credential staging introuvable: $ServiceAccountPath"
}
if (-not (Test-Path -LiteralPath $WebConfigPath -PathType Leaf)) {
    throw "Configuration Web staging introuvable: $WebConfigPath"
}

$serviceAccount = Get-Content -LiteralPath $ServiceAccountPath -Raw | ConvertFrom-Json
if ($serviceAccount.project_id -ne $stagingProjectId -or $serviceAccount.project_id -eq $productionProjectId) {
    throw 'Le credential Admin doit appartenir exclusivement à fintrace-green-staging.'
}
Require-Value 'client_email Admin staging' $serviceAccount.client_email
Require-Value 'private_key Admin staging' $serviceAccount.private_key

$webConfig = Get-Content -LiteralPath $WebConfigPath -Raw | ConvertFrom-Json
if ($webConfig.projectId -ne $stagingProjectId -or $webConfig.projectId -eq $productionProjectId) {
    throw 'La configuration Web doit appartenir exclusivement à fintrace-green-staging.'
}
foreach ($field in @('apiKey', 'authDomain', 'storageBucket', 'messagingSenderId', 'appId')) {
    Require-Value "configuration Web staging: $field" $webConfig.$field
}

if ([string]::IsNullOrWhiteSpace($JwtSecret)) {
    $bytes = New-Object byte[] 48
    [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
    $JwtSecret = [Convert]::ToBase64String($bytes)
}

$measurementId = ''
if ($null -ne $webConfig.measurementId) {
    $measurementId = [string]$webConfig.measurementId
}

# Docker Desktop may use an internal egress proxy that is not automatically
# inherited by build containers. Read it from the active daemon only when the
# caller did not explicitly provide proxy variables. No proxy value is stored
# in the repository and all process variables are restored afterwards.
function Normalize-ProxyUrl([string]$ProxyValue) {
    if ([string]::IsNullOrWhiteSpace($ProxyValue)) {
        return $null
    }
    if ($ProxyValue -match '^[a-zA-Z][a-zA-Z0-9+.-]*://') {
        return $ProxyValue
    }
    return "http://$ProxyValue"
}

$dockerHttpProxy = (& docker info --format '{{.HTTPProxy}}').Trim()
$dockerHttpsProxy = (& docker info --format '{{.HTTPSProxy}}').Trim()
$dockerNoProxy = (& docker info --format '{{.NoProxy}}').Trim()
if ($LASTEXITCODE -ne 0) {
    throw 'Impossible de lire la configuration réseau du démon Docker.'
}

$httpProxy = if ([string]::IsNullOrWhiteSpace($env:HTTP_PROXY)) { Normalize-ProxyUrl $dockerHttpProxy } else { $env:HTTP_PROXY }
$httpsProxy = if ([string]::IsNullOrWhiteSpace($env:HTTPS_PROXY)) { Normalize-ProxyUrl $dockerHttpsProxy } else { $env:HTTPS_PROXY }
$noProxy = if ([string]::IsNullOrWhiteSpace($env:NO_PROXY)) { $dockerNoProxy } else { $env:NO_PROXY }

$variables = @{
    'FIREBASE_PROJECT_ID' = $stagingProjectId
    'FIREBASE_SERVICE_ACCOUNT_HOST_PATH' = (Resolve-Path -LiteralPath $ServiceAccountPath).Path
    'FIREBASE_API_KEY' = $webConfig.apiKey
    'FIREBASE_AUTH_DOMAIN' = $webConfig.authDomain
    'FIREBASE_STORAGE_BUCKET' = $webConfig.storageBucket
    'FIREBASE_MESSAGING_SENDER_ID' = $webConfig.messagingSenderId
    'FIREBASE_APP_ID' = $webConfig.appId
    # Keep the shell's production .env from supplying an Analytics value when
    # the staging web configuration does not define one.
    'FIREBASE_MEASUREMENT_ID' = $measurementId
    'VITE_API_URL' = 'http://localhost:18080/api'
    'VITE_FINTRACE_ENV' = 'staging'
    'JWT_SECRET' = $JwtSecret
    'HTTP_PROXY' = $httpProxy
    'HTTPS_PROXY' = $httpsProxy
    'NO_PROXY' = $noProxy
    'FIRESTORE_EMULATOR_HOST' = $null
    'FIREBASE_AUTH_EMULATOR_HOST' = $null
    'FIREBASE_STORAGE_EMULATOR_HOST' = $null
}
$previous = @{}
foreach ($entry in $variables.GetEnumerator()) {
    $previous[$entry.Key] = [Environment]::GetEnvironmentVariable($entry.Key, 'Process')
}

try {
    foreach ($entry in $variables.GetEnumerator()) {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    }

    # Keep an ignored local Vite profile for direct `npm run build -- --mode
    # staging` use. Firebase Web values are public client configuration, while
    # Admin credentials remain outside this file and outside Git.
    @(
        "VITE_FINTRACE_ENV=staging"
        "VITE_FIREBASE_API_KEY=$($webConfig.apiKey)"
        "VITE_FIREBASE_AUTH_DOMAIN=$($webConfig.authDomain)"
        "VITE_FIREBASE_PROJECT_ID=$stagingProjectId"
        "VITE_FIREBASE_STORAGE_BUCKET=$($webConfig.storageBucket)"
        "VITE_FIREBASE_MESSAGING_SENDER_ID=$($webConfig.messagingSenderId)"
        "VITE_FIREBASE_APP_ID=$($webConfig.appId)"
        "VITE_FIREBASE_MEASUREMENT_ID=$measurementId"
        "VITE_API_URL=http://localhost:18080/api"
    ) | Set-Content -LiteralPath $adminStagingEnvFile -Encoding utf8

    if ($NoCache) {
        & docker compose -f $composeFile build --no-cache
        if ($LASTEXITCODE -ne 0) {
            throw "La reconstruction staging sans cache a échoué (exit $LASTEXITCODE)."
        }
        & docker compose -f $composeFile up -d
    } else {
        & docker compose -f $composeFile up -d --build
    }
    if ($LASTEXITCODE -ne 0) {
        throw "La stack staging n'a pas démarré (exit $LASTEXITCODE)."
    }
} finally {
    foreach ($entry in $previous.GetEnumerator()) {
        [Environment]::SetEnvironmentVariable($entry.Key, $entry.Value, 'Process')
    }
}
