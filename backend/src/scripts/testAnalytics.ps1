$token = $env:ADMIN_TOKEN

$headers = @{
    'Authorization' = "Bearer $token"
    'Content-Type' = 'application/json'
}

try {
    Write-Host "🔍 Test Analytics Dashboard..."
    $response = Invoke-RestMethod -Uri "http://localhost:3000/api/analytics/dashboard" -Method Get -Headers $headers -TimeoutSec 30
    Write-Host "✅ Analytics Dashboard: OK"
    Write-Host "   • Stats disponibles: $($response.stats | Get-Member -MemberType NoteProperty | Select-Object -ExpandProperty Name)"
} catch {
    Write-Host "❌ Analytics Dashboard: $($_.Exception.Message)"
}

try {
    Write-Host "🔍 Test Health..."
    $response = Invoke-RestMethod -Uri "http://localhost:3000/api/health" -Method Get -TimeoutSec 10
    Write-Host "✅ Health: OK"
    Write-Host "   • Service: $($response.service)"
    Write-Host "   • Status: $($response.status)"
} catch {
    Write-Host "❌ Health: $($_.Exception.Message)"
}

Write-Host "🏁 Test terminé"
