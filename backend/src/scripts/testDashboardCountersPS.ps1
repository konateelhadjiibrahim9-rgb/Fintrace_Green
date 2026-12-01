$token = $env:ADMIN_TOKEN

$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

try {
    $response = Invoke-RestMethod -Uri "http://localhost:3000/api/counters/dashboard" -Method GET -Headers $headers -TimeoutSec 30
    Write-Host "✅ Dashboard Counters : OK"
    $data = $response.data.data
    Write-Host "📊 DONNÉES DU DASHBOARD:"
    Write-Host "  Utilisateurs (counters): $($data.users.total)"
    Write-Host "  Abonnements (counters): $($data.subscriptions.total)"
    Write-Host "  Transactions (counters): $($data.transactions.total)"
    Write-Host "  Méthode de calcul: $($data.calculationMethod)"
} catch {
    Write-Host "❌ Dashboard Counters : $($_.Exception.Message)"
}
