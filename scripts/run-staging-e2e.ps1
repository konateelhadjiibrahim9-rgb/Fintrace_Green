param(
    [Parameter(Mandatory = $true)]
    [string]$ServiceAccountPath,
    [string]$ApiBaseUrl = 'http://127.0.0.1:3000/api'
)

$ErrorActionPreference = 'Stop'
$stagingProjectId = 'fintrace-green-staging'
$productionProjectId = 'fintrace-green-pro'

if (-not (Test-Path -LiteralPath $ServiceAccountPath -PathType Leaf)) {
    throw "Credential staging introuvable: $ServiceAccountPath"
}

$serviceAccount = Get-Content -LiteralPath $ServiceAccountPath -Raw | ConvertFrom-Json
if ($serviceAccount.project_id -ne $stagingProjectId) {
    throw 'Le credential fourni ne correspond pas au projet Firebase staging attendu.'
}
if ($serviceAccount.project_id -eq $productionProjectId) {
    throw 'Credential de production interdit pour ce runner staging.'
}
if ($ApiBaseUrl -ne 'http://127.0.0.1:3000/api') {
    throw 'Le runner E2E dans le conteneur doit cibler uniquement http://127.0.0.1:3000/api.'
}

$containerName = 'fintrace-staging-backend'
$isRunning = (docker inspect --format '{{.State.Running}}' $containerName 2>$null).Trim()
if ($LASTEXITCODE -ne 0 -or $isRunning -ne 'true') {
    throw 'Le conteneur backend staging doit être démarré avant le test E2E.'
}

# The backend container is the only process with the Docker Desktop proxy
# configured for Firebase Admin. Running the E2E there keeps both the API and
# the teardown on the verified staging transport rather than inheriting host
# proxy settings that may be incomplete.
$containerGuard = @'
const required = process.env.FINTRACE_ENV === 'staging' &&
  process.env.FIREBASE_PROJECT_ID === 'fintrace-green-staging' &&
  !process.env.FIRESTORE_EMULATOR_HOST &&
  !process.env.FIREBASE_AUTH_EMULATOR_HOST;
if (!required) process.exit(1);
'@
$null = docker exec $containerName node -e $containerGuard
if ($LASTEXITCODE -ne 0) {
    throw 'Le conteneur backend ne respecte pas les garde-fous staging requis.'
}

docker exec -e "STAGING_API_BASE_URL=$ApiBaseUrl" $containerName npm run test:e2e:staging
if ($LASTEXITCODE -ne 0) {
    throw "E2E staging échouée (exit $LASTEXITCODE)."
}
