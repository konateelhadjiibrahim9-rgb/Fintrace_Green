$token = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJ1aWQiOiJ4YUZUS2xmQ3RWa3cxMkt5OEd2OSIsImVtYWlsIjoiYWRtaW5AZmludHJhY2UuY2kiLCJyb2xlIjoic3VwZXJhZG1pbiIsImlhdCI6MTc3MzkyMTAwMywiZXhwIjoxNzc0MDA3NDAzfQ.-9mJgVo4cbWaK8fIS3_ry45UVEy98kZ58WnKqjE_8lo"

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
