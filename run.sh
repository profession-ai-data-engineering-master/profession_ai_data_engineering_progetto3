#!/usr/bin/env bash
# Avvia il database, attende che sia pronto e carica la vista in un solo comando.
set -euo pipefail
cd "$(dirname "$0")"

SQL_FILE="profession_ai_data_engineering_progetto3.sql"

echo "==> Avvio del database (build + up)..."
docker compose up -d --build

echo "==> Attendo che MySQL sia healthy..."
status=""
for _ in $(seq 1 60); do
  status=$(docker inspect --format '{{.State.Health.Status}}' banca_db 2>/dev/null || echo "")
  [ "$status" = "healthy" ] && break
  sleep 3
done
if [ "$status" != "healthy" ]; then
  echo "ERRORE: MySQL non e' diventato healthy in tempo (stato: ${status:-assente})." >&2
  docker logs --tail 20 banca_db >&2 || true
  exit 1
fi

echo "==> Carico la vista DATI_DENORMALIZZATI_BANCA..."
docker compose exec -T db mysql -uroot -prootpwd < "$SQL_FILE" > /dev/null

echo "==> Verifica:"
echo "SELECT COUNT(*) AS clienti FROM DATI_DENORMALIZZATI_BANCA;" \
  | docker compose exec -T db mysql -uroot -prootpwd banca

echo
echo "DB pronto su localhost:3306  (user: root  pwd: rootpwd  schema: banca)."
echo "Per fermarlo e ripulire:  docker compose down -v"
