# ---------------------- STAGE 1: downloader --------------------------
FROM python:3.11-slim AS downloader

RUN pip install --no-cache-dir gdown==6.1.0

# Scarica il dump in /tmp (forma URL: gdown >= 5 ha rimosso il flag --id)
RUN gdown "https://drive.google.com/uc?id=1l54AQ2xGgP-1X6AU8nF53IOCt83I_h88" -O /tmp/db_bancario.sql

# ---------------------- STAGE 2: mysql -------------------------------
FROM mysql:8.0

ENV MYSQL_ROOT_PASSWORD=rootpwd

# Copio il dump dove l’entrypoint MySQL lo troverà.
# --chmod=0644 garantisce che l'utente `mysql` possa leggerlo (altrimenti
# l'init fallisce con "Permission denied" e il container non parte).
COPY --chmod=0644 --from=downloader /tmp/db_bancario.sql /docker-entrypoint-initdb.d/00_db_bancario.sql
