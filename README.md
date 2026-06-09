# Analisi dei clienti di una banca — feature engineering in SQL

[![CI](https://github.com/profession-ai-data-engineering-master/profession_ai_data_engineering_progetto3/actions/workflows/ci.yml/badge.svg)](https://github.com/profession-ai-data-engineering-master/profession_ai_data_engineering_progetto3/actions/workflows/ci.yml)

Costruzione di una **tabella denormalizzata di feature comportamentali** per il
training di modelli di *machine learning* supervisionato, a partire da un database
bancario (MySQL 8). Il progetto include un **ambiente Docker riproducibile in un
comando**, **asserzioni di validazione**, **lint SQL** e una **CI** che li esegue tutti.

## Il problema

L'azienda **Banking Intelligence** vuole prevedere i comportamenti futuri dei propri
clienti (acquisto di nuovi prodotti, abbandono, rischio, frodi) a partire dai dati
transazionali e dal possesso di prodotti. Per alimentare i modelli serve una tabella
**una-riga-per-cliente** che riassuma, in feature numeriche, l'attività finanziaria di
ciascun cliente.

Il valore di questa tabella: predizione del churn, gestione del rischio,
personalizzazione delle offerte e rilevazione di anomalie/frodi — tutto a partire da un
unico dataset pronto per il training.

## I dati

Il database `banca` è composto da **5 tabelle** (dump scaricabile da
[Google Drive](https://drive.google.com/file/d/1l54AQ2xGgP-1X6AU8nF53IOCt83I_h88/view)):

| Tabella | Contenuto |
|---|---|
| `cliente` | anagrafica (nome, cognome, data di nascita) |
| `conto` | conti posseduti dai clienti |
| `tipo_conto` | tipologie di conto: *Base, Business, Privati, Famiglie* |
| `tipo_transazione` | tipi di transazione, con `segno` `+` (entrata) o `-` (uscita) |
| `transazioni` | movimenti (data, importo) sui conti |

Schema e relazioni completi nel [**diagramma ER**](docs/er-diagram.md).

## La soluzione

La vista [`DATI_DENORMALIZZATI_BANCA`](sql/01_create_view.sql)
produce **una riga per cliente** con **27 colonne** (`id_cliente` + 26 feature),
ottenute con `LEFT JOIN` `cliente → conto → transazioni` e aggregazioni condizionali
(`CASE`) su segno della transazione e tipologia di conto:

- **anagrafica**: età del cliente;
- **transazioni** (totali su tutti i conti): numero e importo, in entrata e in uscita;
- **conti posseduti**: totale e per ciascuna delle 4 tipologie;
- **transazioni per tipologia di conto**: numero e importo, in entrata e in uscita,
  per ciascuna tipologia.

Descrizione, tipo e regola di calcolo di ogni feature nel
[**data dictionary**](docs/data-dictionary.md).

## Ottimizzazione

La query di partenza impiegava **~1,55 s**; dopo un intervento mirato sullo schema scende
a **~120 ms** (misurazione con `NOW(3)`/`TIMEDIFF`). Gli interventi:

- **chiavi primarie** su tutte le tabelle e **chiavi esterne** per l'integrità referenziale;
- **indice covering** su `transazioni (id_conto, id_tipo_trans, importo)` — copre i `JOIN`
  e l'aggregazione degli importi senza accessi alla tabella;
- **indice composito** su `conto (id_cliente, id_tipo_conto)`.

La dimostrazione vive in uno script separato e **opzionale**,
[`sql/02_tuning_demo.sql`](sql/02_tuning_demo.sql): misura il tempo prima e dopo,
applica gli indici e poi **ripristina lo schema originale** — non altera lo stato finale
del database e non è necessaria per usare la vista.

## Come riprodurre

Prerequisito: **Docker** (con Docker Compose).

L'ambiente è riproducibile in **un solo comando**. Lo script avvia MySQL (il dump del
database viene scaricato automaticamente durante il build), ne attende lo stato *healthy*
e carica la vista `DATI_DENORMALIZZATI_BANCA`:

```bash
# Linux / macOS
./run.sh
```

```powershell
# Windows
./run.ps1
```

In alternativa, manualmente:

```bash
docker compose up -d --build        # avvia DB (localhost:3306) + Adminer (localhost:8080)
docker compose exec -T db mysql -uroot -prootpwd < sql/01_create_view.sql
docker compose down -v              # ferma e ripulisce
```

Connessione: `localhost:3306`, schema `banca`. Due utenti: `root`/`rootpwd` (amministrativo,
usato per il setup) e `analyst`/`analyst` (**sola lettura**, pensato per esplorare i dati —
vedi sotto).

### Fare query senza installare nulla — Adminer

Lo stack include **[Adminer](https://www.adminer.org/)**, un'interfaccia web per esplorare
le tabelle e scrivere query con punta-e-clicca. Dopo l'avvio apri
**[http://localhost:8080](http://localhost:8080)** e accedi con l'utente di **sola lettura**
`analyst` (così esplori i dati senza usare l'utenza amministrativa `root`):

| Campo | Valore |
|---|---|
| Sistema | MySQL |
| Server | `db` (precompilato) |
| Utente | `analyst` |
| Password | `analyst` |
| Database | `banca` |

Da lì puoi interrogare la vista `DATI_DENORMALIZZATI_BANCA` o le tabelle sorgente, ordinare,
filtrare ed esportare i risultati senza alcun client MySQL locale. L'utente `analyst` ha il
solo privilegio `SELECT` sullo schema `banca`: può leggere tutto, ma non modificare nulla.

### Tour guidato (consigliato)

La vista di feature ha 27 colonne: ottime per un modello, ma poco parlanti per chi la apre
per la prima volta. Il tour la rende leggibile traducendo i numeri in **cinque domande che
una banca si pone davvero** — e mostra il punto chiave del progetto: churn, rischio, valore,
segmentazione e anomalie nascono *tutti* da quell'unico dataset.

Nel menu di Adminer trovi le **viste `tour_*`**, una per domanda. Apri per prima
**`tour_0_inizia_qui`** (è la mappa del percorso), poi segui i passi:

| Vista | Domanda di business |
|---|---|
| `tour_1_clienti_dormienti` | Chi rischia di abbandonarci? (churn / riattivazione) |
| `tour_2_clienti_saldo_negativo` | Quali clienti sono a rischio finanziario? |
| `tour_3_clienti_piu_preziosi` | Quali sono i clienti di maggior valore? (up/cross-selling) |
| `tour_4_distribuzione_conti` | Com'è composto il portafoglio conti? (segmentazione) |
| `tour_5_squilibrio_entrate_uscite` | Ci sono comportamenti anomali? (rischio / frodi) |

Tutte partono dalla vista di feature `DATI_DENORMALIZZATI_BANCA`, mostrando concretamente
*a cosa serve*. Sono definite in [`sql/03_recruiter_tour.sql`](sql/03_recruiter_tour.sql) e
vengono caricate automaticamente da `run.sh`/`run.ps1`.

### Demo di tuning (opzionale)

Per riprodurre le misure di performance prima/dopo l'ottimizzazione dello schema:

```bash
docker compose exec -T db mysql -uroot -prootpwd banca < sql/02_tuning_demo.sql
```

> Il dump contiene ~15.000 record: il container disabilita binlog e durabilità
> (`--skip-log-bin`, `--innodb-flush-log-at-trx-commit=0`) per inizializzarsi in
> pochi secondi — scelta adeguata a un database usa-e-getta per analisi/CI.

## Qualità

- **Asserzioni di validazione** ([`tests/assertions.sql`](tests/assertions.sql)): sanity
  check sulla vista (una riga per cliente, coerenza tra totali e somme per tipologia,
  range di `eta`, assenza di `NULL` inattesi). Falliscono in modo rilevabile (`SIGNAL`).
- **Lint SQL** con [SQLFluff](.sqlfluff) (dialect MySQL).
- **CI** ([GitHub Actions](.github/workflows/ci.yml)): a ogni push/PR avvia il DB, crea la
  vista, esegue asserzioni e lint.

## Documentazione

- [Diagramma ER](docs/er-diagram.md) — schema delle 5 tabelle sorgente e relazioni.
- [Data dictionary](docs/data-dictionary.md) — le 27 colonne della vista: descrizione, tipo
  e regola di calcolo.

## Struttura del repository

```
sql/01_create_view.sql                          la vista (il deliverable)
sql/02_tuning_demo.sql                           demo di tuning, opzionale
sql/03_recruiter_tour.sql                        tour guidato (viste tour_*) per Adminer
docker/10_readonly_user.sql                      crea l'utente di sola lettura `analyst`
tests/assertions.sql                            asserzioni di validazione
docs/                                           diagramma ER e data dictionary
Dockerfile · docker-compose.yml · run.sh/.ps1   ambiente MySQL + Adminer riproducibile
.sqlfluff · .sqlfluffignore                     configurazione lint SQL
.github/workflows/ci.yml                        pipeline CI
```
