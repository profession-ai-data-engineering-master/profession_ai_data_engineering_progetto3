-- Asserzioni di validazione (sanity check) sulla vista DATI_DENORMALIZZATI_BANCA.
--
-- Ogni asserzione che fallisce solleva un errore (SIGNAL SQLSTATE '45000'):
-- il client `mysql` esce con codice != 0, così lo script segnala l'incoerenza
-- sia in locale sia in CI.
--
-- Prerequisito: la vista DATI_DENORMALIZZATI_BANCA deve esistere
-- (creata da profession_ai_data_engineering_progetto3.sql).
--
-- Esecuzione:
--   docker compose exec -T db mysql -uroot -prootpwd banca < tests/assertions.sql

USE banca;

DROP PROCEDURE IF EXISTS assert_dati_denormalizzati;

DELIMITER $$

CREATE PROCEDURE assert_dati_denormalizzati()
BEGIN
    DECLARE v BIGINT;

    -- 1. Una riga per cliente distinto.
    SELECT COUNT(*) - COUNT(DISTINCT id_cliente) INTO v
    FROM DATI_DENORMALIZZATI_BANCA;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 1: la vista non ha una riga per cliente distinto';
    END IF;

    -- 2. eta sempre valorizzata e plausibile (0 < eta < 130).
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE eta IS NULL OR eta <= 0 OR eta >= 130;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 2: eta nulla o fuori range (0, 130)';
    END IF;

    -- 3. Nessun NULL inatteso nelle colonne aggregate (conteggi e importi).
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE numero_di_transazioni_in_uscita IS NULL
        OR numero_di_transazioni_in_entrata IS NULL
        OR importo_totale_transato_in_uscita IS NULL
        OR importo_totale_transato_in_entrata IS NULL
        OR numero_totale_di_conti_posseduti IS NULL;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 3: NULL inatteso in una colonna aggregata';
    END IF;

    -- 4. Conti totali = somma dei conti per tipologia.
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE numero_totale_di_conti_posseduti <>
        numero_di_conti_posseduti_conto_base
        + numero_di_conti_posseduti_conto_business
        + numero_di_conti_posseduti_conto_privati
        + numero_di_conti_posseduti_conto_famiglie;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 4: conti totali != somma dei conti per tipologia';
    END IF;

    -- 5. Transazioni in uscita totali = somma per tipologia di conto.
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE numero_di_transazioni_in_uscita <>
        numero_di_transazioni_in_uscita_conto_base
        + numero_di_transazioni_in_uscita_conto_business
        + numero_di_transazioni_in_uscita_conto_privati
        + numero_di_transazioni_in_uscita_conto_famiglie;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 5: transazioni in uscita totali != somma per tipologia';
    END IF;

    -- 6. Transazioni in entrata totali = somma per tipologia di conto.
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE numero_di_transazioni_in_entrata <>
        numero_di_transazioni_in_entrata_conto_base
        + numero_di_transazioni_in_entrata_conto_business
        + numero_di_transazioni_in_entrata_conto_privati
        + numero_di_transazioni_in_entrata_conto_famiglie;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 6: transazioni in entrata totali != somma per tipologia';
    END IF;

    -- 7. Importi in uscita: totale = somma per tipologia (tolleranza float).
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE ABS(importo_totale_transato_in_uscita - (
        importo_transato_in_uscita_conto_base
        + importo_transato_in_uscita_conto_business
        + importo_transato_in_uscita_conto_privati
        + importo_transato_in_uscita_conto_famiglie
    )) > 0.01;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 7: importi in uscita totali != somma per tipologia';
    END IF;

    -- 8. Importi in entrata: totale = somma per tipologia (tolleranza float).
    SELECT COUNT(*) INTO v
    FROM DATI_DENORMALIZZATI_BANCA
    WHERE ABS(importo_totale_transato_in_entrata - (
        importo_transato_in_entrata_conto_base
        + importo_transato_in_entrata_conto_business
        + importo_transato_in_entrata_conto_privati
        + importo_transato_in_entrata_conto_famiglie
    )) > 0.01;
    IF v <> 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'ASSERT 8: importi in entrata totali != somma per tipologia';
    END IF;

    SELECT 'Tutte le asserzioni superate' AS esito;
END$$

DELIMITER ;

CALL assert_dati_denormalizzati();
DROP PROCEDURE assert_dati_denormalizzati;
