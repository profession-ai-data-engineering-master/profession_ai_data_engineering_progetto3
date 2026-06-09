-- Tour guidato per chi esplora il progetto (es. un recruiter su Adminer).
--
-- Crea alcune viste dai nomi parlanti che compaiono nel menu di Adminer: ognuna
-- risponde con un click a una domanda di business sul problema bancario
-- (churn, rischio, valore, segmentazione, anomalie), partendo dalla vista di
-- feature DATI_DENORMALIZZATI_BANCA. La vista `tour_0_inizia_qui` racconta il
-- percorso. Tutte sono in sola lettura: l'utente `analyst` puo' aprirle.
--
-- Esecuzione: docker compose exec -T db mysql -uroot -prootpwd banca < sql/03_recruiter_tour.sql

USE banca;

-- Introduzione: apri questa vista per prima, poi segui i passi 1 -> 5.
CREATE OR REPLACE VIEW tour_0_inizia_qui AS
SELECT
    0 AS passo,
    'Inizia qui' AS tema,
    'Banking Intelligence vuole prevedere abbandono, rischio e frodi dei clienti. La vista DATI_DENORMALIZZATI_BANCA riassume ogni cliente in 26 feature numeriche. Le viste da tour_1 a tour_5 ti guidano attraverso 5 domande di business.' AS racconto,
    'tour_1_clienti_dormienti' AS apri_la_vista
UNION ALL
SELECT
    1 AS passo,
    'Chi rischia di abbandonarci?' AS tema,
    '58 clienti su 200 non hanno conti e non registrano transazioni: sono dormienti, il primo bersaglio per prevenire la fuga dei clienti e per le campagne di riattivazione.' AS racconto,
    'tour_1_clienti_dormienti' AS apri_la_vista
UNION ALL
SELECT
    2 AS passo,
    'Quali clienti sono a rischio finanziario?' AS tema,
    'Ordinando per saldo netto (entrate meno uscite) emergono i clienti che spendono molto oltre le proprie entrate: input prezioso per la gestione del rischio.' AS racconto,
    'tour_2_clienti_saldo_negativo' AS apri_la_vista
UNION ALL
SELECT
    3 AS passo,
    'Quali sono i clienti di maggior valore?' AS tema,
    'I clienti con maggiori entrate sono i candidati naturali a up-selling, cross-selling e offerte dedicate.' AS racconto,
    'tour_3_clienti_piu_preziosi' AS apri_la_vista
UNION ALL
SELECT
    4 AS passo,
    'Come e composto il portafoglio conti?' AS tema,
    'La distribuzione dei conti per tipologia (Base, Business, Privati, Famiglie) orienta prodotti e azioni di marketing.' AS racconto,
    'tour_4_distribuzione_conti' AS apri_la_vista
UNION ALL
SELECT
    5 AS passo,
    'Ci sono comportamenti anomali?' AS tema,
    'Un rapporto uscite/entrate molto alto segnala possibile stress finanziario o anomalie da approfondire, fino a potenziali frodi.' AS racconto,
    'tour_5_squilibrio_entrate_uscite' AS apri_la_vista
ORDER BY passo;

-- Passo 1 — Churn: clienti senza alcuna attivita (dormienti).
CREATE OR REPLACE VIEW tour_1_clienti_dormienti AS
SELECT
    id_cliente,
    eta,
    numero_totale_di_conti_posseduti,
    numero_di_transazioni_in_entrata + numero_di_transazioni_in_uscita AS transazioni_totali
FROM DATI_DENORMALIZZATI_BANCA
WHERE numero_di_transazioni_in_entrata + numero_di_transazioni_in_uscita = 0
ORDER BY id_cliente;

-- Passo 2 — Rischio: i 15 clienti con il saldo netto piu negativo.
CREATE OR REPLACE VIEW tour_2_clienti_saldo_negativo AS
SELECT
    id_cliente,
    eta,
    ROUND(importo_totale_transato_in_entrata, 2) AS entrate,
    ROUND(importo_totale_transato_in_uscita, 2) AS uscite,
    ROUND(importo_totale_transato_in_entrata + importo_totale_transato_in_uscita, 2) AS saldo_netto
FROM DATI_DENORMALIZZATI_BANCA
WHERE numero_di_transazioni_in_entrata + numero_di_transazioni_in_uscita > 0
ORDER BY saldo_netto ASC
LIMIT 15;

-- Passo 3 — Valore: i 15 clienti con piu entrate.
CREATE OR REPLACE VIEW tour_3_clienti_piu_preziosi AS
SELECT
    id_cliente,
    eta,
    numero_di_transazioni_in_entrata AS movimenti_in_entrata,
    numero_totale_di_conti_posseduti,
    ROUND(importo_totale_transato_in_entrata, 2) AS entrate
FROM DATI_DENORMALIZZATI_BANCA
ORDER BY importo_totale_transato_in_entrata DESC
LIMIT 15;

-- Passo 4 — Segmentazione: quanti conti per tipologia in tutta la clientela.
CREATE OR REPLACE VIEW tour_4_distribuzione_conti AS
SELECT
    SUM(numero_di_conti_posseduti_conto_base) AS conti_base,
    SUM(numero_di_conti_posseduti_conto_business) AS conti_business,
    SUM(numero_di_conti_posseduti_conto_privati) AS conti_privati,
    SUM(numero_di_conti_posseduti_conto_famiglie) AS conti_famiglie,
    SUM(numero_totale_di_conti_posseduti) AS conti_totali
FROM DATI_DENORMALIZZATI_BANCA;

-- Passo 5 — Anomalie: clienti con il rapporto uscite/entrate piu alto.
CREATE OR REPLACE VIEW tour_5_squilibrio_entrate_uscite AS
SELECT
    id_cliente,
    eta,
    ROUND(importo_totale_transato_in_entrata, 2) AS entrate,
    ROUND(importo_totale_transato_in_uscita, 2) AS uscite,
    ROUND(-importo_totale_transato_in_uscita / importo_totale_transato_in_entrata, 2) AS rapporto_uscite_su_entrate
FROM DATI_DENORMALIZZATI_BANCA
WHERE importo_totale_transato_in_entrata > 0
ORDER BY rapporto_uscite_su_entrate DESC
LIMIT 15;
