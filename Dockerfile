# ---------------------- STAGE 1: downloader --------------------------
FROM python:3.11-slim AS downloader

RUN pip install --no-cache-dir gdown

# Scarica il dump in /tmp
RUN gdown --id 1l54AQ2xGgP-1X6AU8nF53IOCt83I_h88 -O /tmp/db_bancario.sql

# ---------------------- STAGE 2: mysql -------------------------------
FROM mysql:8.0

ENV MYSQL_ROOT_PASSWORD=rootpwd

# Copio il dump dove l’entrypoint MySQL lo troverà
COPY --from=downloader /tmp/db_bancario.sql /docker-entrypoint-initdb.d/00_db_bancario.sql
