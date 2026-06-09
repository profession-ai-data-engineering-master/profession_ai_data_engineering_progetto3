-- Utente di sola lettura per esplorare il database `banca` (es. da Adminer)
-- senza usare root. Viene eseguito una sola volta all'inizializzazione del
-- container, dopo il caricamento del dump (file in /docker-entrypoint-initdb.d/
-- eseguiti in ordine alfabetico: 00_ = dump, 10_ = questo).
--
-- GRANT SELECT a livello di schema copre anche la vista DATI_DENORMALIZZATI_BANCA
-- creata in seguito: `analyst` puo' leggere tabelle e vista, ma non scrivere.

CREATE USER IF NOT EXISTS 'analyst'@'%' IDENTIFIED BY 'analyst';
GRANT SELECT ON banca.* TO 'analyst'@'%';
FLUSH PRIVILEGES;
