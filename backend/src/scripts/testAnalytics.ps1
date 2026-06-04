$token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJhZG1pbl9maW50cmFjZV8wMDEiLCJlbWFpbCI6ImFkbWluQGZpbnRyYWNlLmNpIiwicm9sZSI6InN1cGVyX2FkbWluIiwiaWF0IjoxNzEzODQ0MTM3LCJleHAiOjE3MTM4NDc3Mzd9.7wYd8XJgVhQJh8M5vK9qLhN8PqX7m6K2nL4fQ9rP3sT8"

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
