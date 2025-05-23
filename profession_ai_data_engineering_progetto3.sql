/*PIANIFICAZIONE
 * Per questo progetto ho instanziato in locale un contaiener docker per mysql mysql:8.0
 * ed ho sfruttato il multistaging utilizzando anche un container python per caricare il
 * dump del database all'inizializzazione
 * Dockerfile:
 * 
 * FROM python:3.11-slim AS downloader
 * RUN pip install --no-cache-dir gdown
 * RUN gdown --id 1l54AQ2xGgP-1X6AU8nF53IOCt83I_h88 -O /tmp/db_bancario.sql
 * FROM mysql:8.0
 * ENV MYSQL_ROOT_PASSWORD=rootpwd
 * COPY --from=downloader /tmp/db_bancario.sql /docker-entrypoint-initdb.d/00_db_bancario.sql
 * 
 * comando per buildare:
 * docker build -t mysql-banca:latest .
 * 
 * comando per lanciare il container:
 * docker run -d --name banca_db -p 3306:3306 mysql-banca:latest
 * 
 * Ho preferito docker all'installazione diretta sulla macchina per pulizia e comodità.
 * 
 * Per lo svolgimento in una prima fase mi sono limitato alla scrittura della query ma in ottica futura (ed avendolo già fatto per diversi progetti),
 * mi sono dedicato ad un ottimizzazione basilare dello schema per massimizzare le performance. Usando explain analyze e ragionando soprattutto
 * su join e aggregazioni ho in un primo momento relazionato il dato e successivamente aggiunto gli indici necessari.
 * */

/*
 * SCRITTURA DELLA QUERY
 * Di seguito la query richiesta, che ho deciso di trasformare in vista per 
 * facilitare il calcolo delle performance e rendere il codice meno verboso.
 * */

use banca;
CREATE OR REPLACE VIEW DATI_DENORMALIZZATI_BANCA 
AS
select 
c.id_cliente,
max(TIMESTAMPDIFF(YEAR, c.data_nascita, CURRENT_DATE)) AS eta,
count(case when tt.segno = '-' then 1 else null end) as numero_di_transazioni_in_uscita,
count(case when tt.segno = '+' then 1 else null end) as numero_di_transazioni_in_entrata,
sum(case when tt.segno = '-' then t.importo else 0 end) as importo_totale_transato_in_uscita,
sum(case when tt.segno = '+' then t.importo else 0 end) as importo_totale_transato_in_entrata,
count(distinct c2.id_conto) as numero_totale_di_conti_posseduti,
count(distinct(case when tc.desc_tipo_conto = 'Conto Base' then c2.id_conto else null end)) as numero_di_conti_posseduti_conto_base,
count(distinct(case when tc.desc_tipo_conto = 'Conto Business' then c2.id_conto else null end)) as numero_di_conti_posseduti_conto_business,
count(distinct(case when tc.desc_tipo_conto = 'Conto Privati' then c2.id_conto else null end)) as numero_di_conti_posseduti_conto_privati,
count(distinct(case when tc.desc_tipo_conto = 'Conto Famiglie' then c2.id_conto else null end)) as numero_di_conti_posseduti_conto_famiglie,
count(case when tc.desc_tipo_conto = 'Conto Base' and tt.segno = '-' then 1 else null end) as numero_di_transazioni_in_uscita_conto_base,
count(case when tc.desc_tipo_conto = 'Conto Business' and tt.segno = '-' then 1 else null end) as numero_di_transazioni_in_uscita_conto_business,
count(case when tc.desc_tipo_conto = 'Conto Privati' and tt.segno = '-' then 1 else null end) as numero_di_transazioni_in_uscita_conto_privati,
count(case when tc.desc_tipo_conto = 'Conto Famiglie' and tt.segno = '-' then 1 else null end) as numero_di_transazioni_in_uscita_conto_famiglie,
count(case when tc.desc_tipo_conto = 'Conto Base' and tt.segno = '+' then 1 else null end) as numero_di_transazioni_in_entrata_conto_base,
count(case when tc.desc_tipo_conto = 'Conto Business' and tt.segno = '+' then 1 else null end) as numero_di_transazioni_in_entrata_conto_business,
count(case when tc.desc_tipo_conto = 'Conto Privati' and tt.segno = '+' then 1 else null end) as numero_di_transazioni_in_entrata_conto_privati,
count(case when tc.desc_tipo_conto = 'Conto Famiglie' and tt.segno = '+' then 1 else null end) as numero_di_transazioni_in_entrata_conto_famiglie,
sum(case when tc.desc_tipo_conto = 'Conto Base' and tt.segno = '-' then t.importo else 0 end) as importo_transato_in_uscita_conto_base,
sum(case when tc.desc_tipo_conto = 'Conto Business' and tt.segno = '-' then t.importo else 0 end) as importo_transato_in_uscita_conto_business,
sum(case when tc.desc_tipo_conto = 'Conto Privati' and tt.segno = '-' then t.importo else 0 end) as importo_transato_in_uscita_conto_privati,
sum(case when tc.desc_tipo_conto = 'Conto Famiglie' and tt.segno = '-' then t.importo else 0 end) as importo_transato_in_uscita_conto_famiglie,
sum(case when tc.desc_tipo_conto = 'Conto Base' and tt.segno = '+' then t.importo else 0 end) as importo_transato_in_entrata_conto_base,
sum(case when tc.desc_tipo_conto = 'Conto Business' and tt.segno = '+' then t.importo else 0 end) as importo_transato_in_entrata_conto_business,
sum(case when tc.desc_tipo_conto = 'Conto Privati' and tt.segno = '+' then t.importo else 0 end) as importo_transato_in_entrata_conto_privati,
sum(case when tc.desc_tipo_conto = 'Conto Famiglie' and tt.segno = '+' then t.importo else 0 end) as importo_transato_in_entrata_conto_famiglie
from cliente c
left join conto c2  on c.id_cliente =c2.id_cliente
left join tipo_conto tc on c2.id_tipo_conto = tc.id_tipo_conto
left join transazioni t on c2.id_conto = t.id_conto 
left join tipo_transazione tt on t.id_tipo_trans = tt.id_tipo_transazione 
GROUP by id_cliente;

/*TUNING:
 * Di seguito l'analisi dei tempi di esecuzione della query, antecedenti
 * e successivi all'ottimizzazione.
 * 
 * NOTA:
 * Essendo che in mysql 8 hanno rimosso il "SET PROFILING" calcolerò il tempo di esecuzione come segue:
 * SET @start := NOW(3);
 * # QUERY
 * SET @end := NOW(3);
 * SELECT TIMEDIFF(@end, @start) AS tempo_totale;
 * */

/*
TEMPO DI ESECUZIONE PRE OTTIMIZZAZIONE:
tempo_totale   |
---------------+
00:00:01.551000|
*/
SET @start := NOW(3);
SELECT *
FROM DATI_DENORMALIZZATI_BANCA;
SET @end := NOW(3);
SELECT TIMEDIFF(@end, @start) AS tempo_totale;


/*
OTTIMIZZAZIONE DELLO SCHEMA PER PERFORMANCE
*/

ALTER TABLE cliente ADD PRIMARY KEY (id_cliente);

ALTER TABLE conto ADD PRIMARY KEY (id_conto);

ALTER TABLE tipo_conto ADD PRIMARY KEY (id_tipo_conto);

ALTER TABLE tipo_transazione ADD PRIMARY KEY (id_tipo_transazione);

ALTER TABLE conto
ADD CONSTRAINT fk_conto_cliente
FOREIGN KEY (id_cliente)
REFERENCES cliente(id_cliente)
ON DELETE CASCADE;

ALTER TABLE conto
ADD CONSTRAINT fk_conto_tipo
FOREIGN KEY (id_tipo_conto)
REFERENCES tipo_conto(id_tipo_conto);

ALTER TABLE transazioni
ADD CONSTRAINT fk_transazioni_conto
FOREIGN KEY (id_conto)
REFERENCES conto(id_conto);

ALTER TABLE transazioni
ADD CONSTRAINT fk_transazioni_tipo
FOREIGN KEY (id_tipo_trans)
REFERENCES tipo_transazione(id_tipo_transazione);

CREATE INDEX idx_transazioni_covering
    ON transazioni (id_conto, id_tipo_trans, importo);

CREATE INDEX idx_conto_cliente_tipo
    ON conto (id_cliente, id_tipo_conto);

/*
TEMPO DI ESECUZIONE POST OTTIMIZZAZIONE:
tempo_totale   |
---------------+
00:00:00.120000|
*/
SET @start := NOW(3);
SELECT *
FROM DATI_DENORMALIZZATI_BANCA;
SET @end := NOW(3);
SELECT TIMEDIFF(@end, @start) AS tempo_totale;

/*
 * RIPRISTINO DELLO SCHEMA ORIGINALE
 */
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

/*
 * CONCLUSIONI:
 * L’ottimizzazione ha prodotto un significativo miglioramento nei tempi di esecuzione, passando da circa 1.5 secondi a 120 millisecondi, 
 * dimostrando l’efficacia dell’intervento sia in termini teorici che pratici. 
 * Questo lavoro conferma quanto una buona progettazione e un’analisi mirata 
 * possano influenzare positivamente le performance complessive di un sistema.
 * Aggiungo che, pur avendo una limitata esperienza nel settore, ritengo fondamentale perquesta tipologia di task che prevedono la denormalizzazione del dato per
 * procedure ETL di tipo batch (per quelle real tima immagino si usino code e diverse tipologie di pipeline, non viste), sia fondamentale ottimizzare l'esecuzione della
 * query a livello di risorse e di tempo. Per tale motivo mi sono dedicato anche a questa fase.
 * */