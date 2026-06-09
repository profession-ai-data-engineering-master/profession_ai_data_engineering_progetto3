#!/usr/bin/env bash
# Avvia il database, attende che sia pronto e carica la vista in un solo comando.
set -euo pipefail
cd "$(dirname "$0")"

SQL_FILE="sql/01_create_view.sql"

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

echo "==> Carico le viste del tour guidato..."
docker compose exec -T db mysql -uroot -prootpwd < "sql/03_recruiter_tour.sql" > /dev/null

echo "==> Verifica:"
echo "SELECT COUNT(*) AS clienti FROM DATI_DENORMALIZZATI_BANCA;" \
  | docker compose exec -T db mysql -uroot -prootpwd banca

echo
echo "Database pronto su localhost:3306 (schema: banca)."
echo "  Esplora i dati (Adminer):  http://localhost:8080"
echo "    Server: db | Utente: analyst | Password: analyst | Database: banca   (sola lettura)"
echo "    Tour guidato: apri la vista 'tour_0_inizia_qui' e segui i passi tour_1 -> tour_5"
echo "  Accesso amministrativo:    Utente: root | Password: rootpwd   (usato per il setup)"
echo "Demo di tuning (opzionale): docker compose exec -T db mysql -uroot -prootpwd banca < sql/02_tuning_demo.sql"
echo "Per fermarlo e ripulire:  docker compose down -v"
