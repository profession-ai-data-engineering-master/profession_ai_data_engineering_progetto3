-- Vista DATI_DENORMALIZZATI_BANCA — il deliverable del progetto.
--
-- Produce una riga per cliente con 26 feature comportamentali (+ id_cliente),
-- pensata come tabella di input per modelli di ML supervisionato.
-- I JOIN cliente -> conto -> transazioni sono LEFT JOIN: un cliente senza
-- conti o senza transazioni compare comunque, con conteggi e importi a 0.
--
-- Descrizione di ogni colonna: ../docs/data-dictionary.md
-- Schema sorgente:             ../docs/er-diagram.md

USE banca;

CREATE OR REPLACE VIEW DATI_DENORMALIZZATI_BANCA AS
SELECT
    c.id_cliente,
    TIMESTAMPDIFF(YEAR, c.data_nascita, CURRENT_DATE) AS eta,
    COUNT(CASE WHEN tt.segno = '-' THEN 1 END) AS numero_di_transazioni_in_uscita,
    COUNT(CASE WHEN tt.segno = '+' THEN 1 END) AS numero_di_transazioni_in_entrata,
    SUM(CASE WHEN tt.segno = '-' THEN t.importo ELSE 0 END) AS importo_totale_transato_in_uscita,
    SUM(CASE WHEN tt.segno = '+' THEN t.importo ELSE 0 END) AS importo_totale_transato_in_entrata,
    COUNT(DISTINCT c2.id_conto) AS numero_totale_di_conti_posseduti,
    COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Base' THEN c2.id_conto END) AS numero_di_conti_posseduti_conto_base,
    COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Business' THEN c2.id_conto END) AS numero_di_conti_posseduti_conto_business,
    COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Privati' THEN c2.id_conto END) AS numero_di_conti_posseduti_conto_privati,
    COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' THEN c2.id_conto END) AS numero_di_conti_posseduti_conto_famiglie,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '-' THEN 1 END) AS numero_di_transazioni_in_uscita_conto_base,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '-' THEN 1 END) AS numero_di_transazioni_in_uscita_conto_business,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '-' THEN 1 END) AS numero_di_transazioni_in_uscita_conto_privati,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '-' THEN 1 END) AS numero_di_transazioni_in_uscita_conto_famiglie,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '+' THEN 1 END) AS numero_di_transazioni_in_entrata_conto_base,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '+' THEN 1 END) AS numero_di_transazioni_in_entrata_conto_business,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '+' THEN 1 END) AS numero_di_transazioni_in_entrata_conto_privati,
    COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '+' THEN 1 END) AS numero_di_transazioni_in_entrata_conto_famiglie,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '-' THEN t.importo ELSE 0 END) AS importo_transato_in_uscita_conto_base,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '-' THEN t.importo ELSE 0 END) AS importo_transato_in_uscita_conto_business,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '-' THEN t.importo ELSE 0 END) AS importo_transato_in_uscita_conto_privati,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '-' THEN t.importo ELSE 0 END) AS importo_transato_in_uscita_conto_famiglie,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '+' THEN t.importo ELSE 0 END) AS importo_transato_in_entrata_conto_base,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '+' THEN t.importo ELSE 0 END) AS importo_transato_in_entrata_conto_business,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '+' THEN t.importo ELSE 0 END) AS importo_transato_in_entrata_conto_privati,
    SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '+' THEN t.importo ELSE 0 END) AS importo_transato_in_entrata_conto_famiglie
FROM cliente AS c
LEFT JOIN conto AS c2 ON c.id_cliente = c2.id_cliente
LEFT JOIN tipo_conto AS tc ON c2.id_tipo_conto = tc.id_tipo_conto
LEFT JOIN transazioni AS t ON c2.id_conto = t.id_conto
LEFT JOIN tipo_transazione AS tt ON t.id_tipo_trans = tt.id_tipo_transazione
GROUP BY c.id_cliente, c.data_nascita;
