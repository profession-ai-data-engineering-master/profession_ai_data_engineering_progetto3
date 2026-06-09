# profession_ai_data_engineering_progetto3# Analisi dei clienti di una banca

## Descrizione del Progetto
L’azienda **Banking Intelligence** vuole sviluppare un modello di *machine learning* supervisionato per prevedere i comportamenti futuri dei propri clienti, basandosi sui dati transazionali e sulle caratteristiche del possesso di prodotti.  
Lo scopo del progetto è creare una **tabella denormalizzata** con una serie di indicatori (*feature*) derivati dalle tabelle disponibili nel database, che rappresentano i comportamenti e le attività finanziarie dei clienti.

## Obiettivo
Creare una tabella di feature per il training di modelli di *machine learning*, arricchendo i dati dei clienti con vari indicatori calcolati a partire dalle loro transazioni e dai conti posseduti.  
La tabella finale sarà riferita all’**ID cliente** e conterrà informazioni sia di tipo quantitativo sia qualitativo.

## Valore Aggiunto
La tabella denormalizzata permetterà di estrarre **feature comportamentali avanzate** per l’addestramento di modelli di *machine learning* supervisionato, fornendo numerosi vantaggi per l’azienda:

- **Predizione del comportamento dei clienti:** analizzando le transazioni e il possesso di prodotti, si possono identificare pattern utili per prevedere azioni future (acquisto di nuovi prodotti o chiusura di conti).  
- **Riduzione del tasso di abbandono:** gli indicatori comportamentali consentono di individuare i clienti a rischio di abbandono, permettendo interventi tempestivi del team marketing.  
- **Miglioramento della gestione del rischio:** la segmentazione basata sui comportamenti finanziari individua i clienti ad alto rischio e ottimizza le strategie di credito e rischio.  
- **Personalizzazione delle offerte:** le feature estratte consentono di personalizzare prodotti e servizi in base alle abitudini e preferenze dei singoli clienti, aumentando la *customer satisfaction*.  
- **Prevenzione delle frodi:** l’analisi di transazioni per tipologia e importi aiuta a rilevare anomalie indicative di frode, migliorando le strategie di sicurezza e prevenzione.

Questi benefici portano a un miglioramento complessivo delle operazioni, maggiore efficienza nella gestione dei clienti e crescita sostenibile del business.

## Struttura del Database
Il database (che puoi *scaricare da qui*) è costituito dalle seguenti tabelle:

1. **`Cliente`**: informazioni personali sui clienti (es. età).  
2. **`Conto`**: informazioni sui conti posseduti dai clienti.  
3. **`Tipo_conto`**: descrizione delle diverse tipologie di conti disponibili.  
4. **`Tipo_transazione`**: tipi di transazione possibili sui conti.  
5. **`Transazioni`**: dettagli delle transazioni effettuate dai clienti sui vari conti.  

## Indicatori Comportamentali da Calcolare
Gli indicatori saranno calcolati per ogni singolo cliente (riferiti a `id_cliente`) e includono:

### Indicatori di base
1. **Età** del cliente (da tabella `Cliente`).

### Indicatori sulle transazioni
2. Numero di **transazioni in uscita** su tutti i conti.  
3. Numero di **transazioni in entrata** su tutti i conti.  
4. **Importo totale** transato in uscita su tutti i conti.  
5. **Importo totale** transato in entrata su tutti i conti.  

### Indicatori sui conti
6. **Numero totale di conti posseduti**.  
7. **Numero di conti posseduti per tipologia** (un indicatore per ogni tipo di conto).  

### Indicatori sulle transazioni per tipologia di conto
8. Numero di transazioni **in uscita per tipologia di conto** (un indicatore per tipo di conto).  
9. Numero di transazioni **in entrata per tipologia di conto** (un indicatore per tipo di conto).  
10. **Importo transato in uscita per tipologia di conto** (un indicatore per tipo di conto).  
11. **Importo transato in entrata per tipologia di conto** (un indicatore per tipo di conto).  

## Piano per la Creazione della Tabella Denormalizzata

1. **Join delle Tabelle**  
   Eseguire una serie di *join* tra le tabelle disponibili nel database per costruire la tabella finale.

2. **Calcolo degli Indicatori**  
   Utilizzare operazioni di aggregazione (`SUM`, `COUNT`, …) per ottenere i totali necessari e popolare gli indicatori descritti sopra.

## Come eseguire

Prerequisito: **Docker** (con Docker Compose).

L'ambiente è riproducibile in **un solo comando**. Lo script avvia MySQL (il dump
del database viene scaricato automaticamente durante il build), ne attende lo stato
*healthy* e carica la vista `DATI_DENORMALIZZATI_BANCA`:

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
docker compose up -d --build        # avvia il DB (MySQL 8.0 su localhost:3306)
docker compose exec -T db mysql -uroot -prootpwd < profession_ai_data_engineering_progetto3.sql
docker compose down -v              # ferma e ripulisce
```

Connessione: `localhost:3306`, utente `root`, password `rootpwd`, schema `banca`.

> Il dump contiene ~15.000 record: il container disabilita binlog e durabilità
> (`--skip-log-bin`, `--innodb-flush-log-at-trx-commit=0`) per inizializzarsi in
> pochi secondi — scelta adeguata a un database usa-e-getta per analisi/CI.

## Documentazione
- [Diagramma ER](docs/er-diagram.md) — schema delle 5 tabelle sorgente e relazioni.
- [Data dictionary](docs/data-dictionary.md) — le 27 feature della vista `DATI_DENORMALIZZATI_BANCA`: descrizione, tipo e regola di calcolo.
