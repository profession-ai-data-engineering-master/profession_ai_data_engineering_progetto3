-- Dimostrazione di tuning (opzionale, NON necessaria per usare la vista).
--
-- Misura il tempo di esecuzione della vista DATI_DENORMALIZZATI_BANCA prima e
-- dopo un intervento mirato sullo schema (chiavi + indici), poi ripristina lo
-- schema originale: la sezione e' dimostrativa e non altera lo stato finale.
--
-- Prerequisito: la vista deve esistere (eseguire prima 01_create_view.sql).
-- Esecuzione:   docker compose exec -T db mysql -uroot -prootpwd banca < sql/02_tuning_demo.sql
--
-- Nota: MySQL 8 ha rimosso SET PROFILING; il tempo si misura con NOW(3)/TIMEDIFF.

USE banca;

-- 1) Tempo PRE-ottimizzazione (schema senza chiavi ne' indici).
--    Riferimento osservato in locale: ~1,55 s.
SET @start := NOW(3);
SELECT * FROM DATI_DENORMALIZZATI_BANCA;
SET @end := NOW(3);
SELECT TIMEDIFF(@end, @start) AS tempo_pre_ottimizzazione;

-- 2) Ottimizzazione dello schema: chiavi primarie, chiavi esterne e indici.
ALTER TABLE cliente ADD PRIMARY KEY (id_cliente);
ALTER TABLE conto ADD PRIMARY KEY (id_conto);
ALTER TABLE tipo_conto ADD PRIMARY KEY (id_tipo_conto);
ALTER TABLE tipo_transazione ADD PRIMARY KEY (id_tipo_transazione);

ALTER TABLE conto
ADD CONSTRAINT fk_conto_cliente
FOREIGN KEY (id_cliente) REFERENCES cliente (id_cliente)
ON DELETE CASCADE;

ALTER TABLE conto
ADD CONSTRAINT fk_conto_tipo
FOREIGN KEY (id_tipo_conto) REFERENCES tipo_conto (id_tipo_conto);

ALTER TABLE transazioni
ADD CONSTRAINT fk_transazioni_conto
FOREIGN KEY (id_conto) REFERENCES conto (id_conto);

ALTER TABLE transazioni
ADD CONSTRAINT fk_transazioni_tipo
FOREIGN KEY (id_tipo_trans) REFERENCES tipo_transazione (id_tipo_transazione);

-- Indice covering: copre i JOIN e l'aggregazione degli importi senza accessi alla tabella.
CREATE INDEX idx_transazioni_covering
ON transazioni (id_conto, id_tipo_trans, importo);

-- Indice composito per il JOIN cliente -> conto e il filtro per tipologia.
CREATE INDEX idx_conto_cliente_tipo
ON conto (id_cliente, id_tipo_conto);

-- 3) Tempo POST-ottimizzazione. Riferimento osservato in locale: ~120 ms.
SET @start := NOW(3);
SELECT * FROM DATI_DENORMALIZZATI_BANCA;
SET @end := NOW(3);
SELECT TIMEDIFF(@end, @start) AS tempo_post_ottimizzazione;

-- 4) Ripristino dello schema originale (la demo non lascia traccia).
ALTER TABLE conto DROP FOREIGN KEY fk_conto_cliente;
ALTER TABLE conto DROP FOREIGN KEY fk_conto_tipo;
ALTER TABLE transazioni DROP FOREIGN KEY fk_transazioni_conto;
ALTER TABLE transazioni DROP FOREIGN KEY fk_transazioni_tipo;
ALTER TABLE cliente DROP PRIMARY KEY;
ALTER TABLE conto DROP PRIMARY KEY;
ALTER TABLE tipo_conto DROP PRIMARY KEY;
ALTER TABLE tipo_transazione DROP PRIMARY KEY;
ALTER TABLE transazioni DROP INDEX idx_transazioni_covering;
ALTER TABLE conto DROP INDEX idx_conto_cliente_tipo;
