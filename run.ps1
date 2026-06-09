# Avvia il database, attende che sia pronto e carica la vista in un solo comando.
$ErrorActionPreference = "Stop"
Set-Location -Path $PSScriptRoot

$SqlFile = "profession_ai_data_engineering_progetto3.sql"

Write-Host "==> Avvio del database (build + up)..."
docker compose up -d --build

Write-Host "==> Attendo che MySQL sia healthy..."
$status = ""
for ($i = 0; $i -lt 60; $i++) {
    $status = (docker inspect --format '{{.State.Health.Status}}' banca_db 2>$null)
    if ($status -eq "healthy") { break }
    Start-Sleep -Seconds 3
}
if ($status -ne "healthy") {
    Write-Error "MySQL non e' diventato healthy in tempo (stato: $status)."
    docker logs --tail 20 banca_db
    exit 1
}

Write-Host "==> Carico la vista DATI_DENORMALIZZATI_BANCA..."
Get-Content $SqlFile -Raw | docker compose exec -T db mysql -uroot -prootpwd | Out-Null

Write-Host "==> Verifica:"
"SELECT COUNT(*) AS clienti FROM DATI_DENORMALIZZATI_BANCA;" |
    docker compose exec -T db mysql -uroot -prootpwd banca

Write-Host ""
Write-Host "DB pronto su localhost:3306  (user: root  pwd: rootpwd  schema: banca)."
Write-Host "Per fermarlo e ripulire:  docker compose down -v"
