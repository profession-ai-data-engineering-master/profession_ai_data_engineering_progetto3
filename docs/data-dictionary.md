# Data dictionary — vista `DATI_DENORMALIZZATI_BANCA`

La vista produce **una riga per cliente** con **27 colonne** (`id_cliente` + 26 feature
comportamentali), pensata come tabella di input per modelli di *machine learning* supervisionato.
Definizione completa nello script
[`../sql/01_create_view.sql`](../sql/01_create_view.sql);
schema sorgente nel [diagramma ER](./er-diagram.md).

Convenzioni usate nel calcolo:
- `segno = '-'` → transazione **in uscita**; `segno = '+'` → **in entrata**
  (da `tipo_transazione`).
- Gli **importi in uscita sono negativi**: nel dump l'importo è già memorizzato col segno
  della transazione, quindi le feature `importo_*_in_uscita_*` assumono valori `≤ 0`. Di
  conseguenza il *saldo netto* di un cliente si ottiene **sommando** entrate e uscite
  (`importo_totale_transato_in_entrata + importo_totale_transato_in_uscita`).
- Le tipologie di conto (`tipo_conto.desc_tipo_conto`) sono quattro:
  *Conto Base*, *Conto Business*, *Conto Privati*, *Conto Famiglie*.
- I `JOIN` cliente→conto→transazioni sono `LEFT JOIN`: un cliente senza conti o
  senza transazioni compare comunque, con conteggi `0` e importi `0`.

## Indicatore di base

| Feature | Tipo | Descrizione | Regola di calcolo |
|---|---|---|---|
| `id_cliente` | INT | Identificativo del cliente (chiave della tabella). | `c.id_cliente` (`GROUP BY`) |
| `eta` | INT | Età del cliente in anni compiuti. | `TIMESTAMPDIFF(YEAR, c.data_nascita, CURRENT_DATE)` (con `data_nascita` nel `GROUP BY`) |

## Transazioni — totali su tutti i conti

| Feature | Tipo | Descrizione | Regola di calcolo |
|---|---|---|---|
| `numero_di_transazioni_in_uscita` | BIGINT | Numero di transazioni in uscita su tutti i conti. | `COUNT(CASE WHEN tt.segno = '-' THEN 1 END)` |
| `numero_di_transazioni_in_entrata` | BIGINT | Numero di transazioni in entrata su tutti i conti. | `COUNT(CASE WHEN tt.segno = '+' THEN 1 END)` |
| `importo_totale_transato_in_uscita` | DOUBLE | Importo totale transato in uscita su tutti i conti. | `SUM(CASE WHEN tt.segno = '-' THEN t.importo ELSE 0 END)` |
| `importo_totale_transato_in_entrata` | DOUBLE | Importo totale transato in entrata su tutti i conti. | `SUM(CASE WHEN tt.segno = '+' THEN t.importo ELSE 0 END)` |

## Conti posseduti

| Feature | Tipo | Descrizione | Regola di calcolo |
|---|---|---|---|
| `numero_totale_di_conti_posseduti` | BIGINT | Numero totale di conti posseduti dal cliente. | `COUNT(DISTINCT c2.id_conto)` |
| `numero_di_conti_posseduti_conto_base` | BIGINT | Conti di tipo *Conto Base* posseduti. | `COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Base' THEN c2.id_conto END)` |
| `numero_di_conti_posseduti_conto_business` | BIGINT | Conti di tipo *Conto Business* posseduti. | `COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Business' THEN c2.id_conto END)` |
| `numero_di_conti_posseduti_conto_privati` | BIGINT | Conti di tipo *Conto Privati* posseduti. | `COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Privati' THEN c2.id_conto END)` |
| `numero_di_conti_posseduti_conto_famiglie` | BIGINT | Conti di tipo *Conto Famiglie* posseduti. | `COUNT(DISTINCT CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' THEN c2.id_conto END)` |

## Transazioni per tipologia di conto — conteggi

| Feature | Tipo | Descrizione | Regola di calcolo |
|---|---|---|---|
| `numero_di_transazioni_in_uscita_conto_base` | BIGINT | Transazioni in uscita sui conti *Base*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '-' THEN 1 END)` |
| `numero_di_transazioni_in_uscita_conto_business` | BIGINT | Transazioni in uscita sui conti *Business*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '-' THEN 1 END)` |
| `numero_di_transazioni_in_uscita_conto_privati` | BIGINT | Transazioni in uscita sui conti *Privati*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '-' THEN 1 END)` |
| `numero_di_transazioni_in_uscita_conto_famiglie` | BIGINT | Transazioni in uscita sui conti *Famiglie*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '-' THEN 1 END)` |
| `numero_di_transazioni_in_entrata_conto_base` | BIGINT | Transazioni in entrata sui conti *Base*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '+' THEN 1 END)` |
| `numero_di_transazioni_in_entrata_conto_business` | BIGINT | Transazioni in entrata sui conti *Business*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '+' THEN 1 END)` |
| `numero_di_transazioni_in_entrata_conto_privati` | BIGINT | Transazioni in entrata sui conti *Privati*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '+' THEN 1 END)` |
| `numero_di_transazioni_in_entrata_conto_famiglie` | BIGINT | Transazioni in entrata sui conti *Famiglie*. | `COUNT(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '+' THEN 1 END)` |

## Transazioni per tipologia di conto — importi

| Feature | Tipo | Descrizione | Regola di calcolo |
|---|---|---|---|
| `importo_transato_in_uscita_conto_base` | DOUBLE | Importo in uscita sui conti *Base*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '-' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_uscita_conto_business` | DOUBLE | Importo in uscita sui conti *Business*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '-' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_uscita_conto_privati` | DOUBLE | Importo in uscita sui conti *Privati*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '-' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_uscita_conto_famiglie` | DOUBLE | Importo in uscita sui conti *Famiglie*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '-' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_entrata_conto_base` | DOUBLE | Importo in entrata sui conti *Base*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Base' AND tt.segno = '+' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_entrata_conto_business` | DOUBLE | Importo in entrata sui conti *Business*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Business' AND tt.segno = '+' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_entrata_conto_privati` | DOUBLE | Importo in entrata sui conti *Privati*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Privati' AND tt.segno = '+' THEN t.importo ELSE 0 END)` |
| `importo_transato_in_entrata_conto_famiglie` | DOUBLE | Importo in entrata sui conti *Famiglie*. | `SUM(CASE WHEN tc.desc_tipo_conto = 'Conto Famiglie' AND tt.segno = '+' THEN t.importo ELSE 0 END)` |

---

## Schema sorgente (sintesi)

| Tabella | Colonne | Note |
|---|---|---|
| `cliente` | `id_cliente` (INT), `nome` (TEXT), `cognome` (TEXT), `data_nascita` (DATE) | Anagrafica cliente. |
| `conto` | `id_conto` (INT), `id_cliente` (INT), `id_tipo_conto` (INT) | Conti posseduti; `id_cliente`→`cliente`, `id_tipo_conto`→`tipo_conto`. |
| `tipo_conto` | `id_tipo_conto` (INT), `desc_tipo_conto` (TEXT) | 4 tipologie: Base, Business, Privati, Famiglie. |
| `tipo_transazione` | `id_tipo_transazione` (INT), `desc_tipo_trans` (TEXT), `segno` (TEXT) | `segno` ∈ {`+`, `-`}. |
| `transazioni` | `data` (DATE), `id_tipo_trans` (INT), `importo` (DOUBLE), `id_conto` (INT) | Movimenti; `id_conto`→`conto`, `id_tipo_trans`→`tipo_transazione`. |

> I tipi riportati riflettono il dump originale (`cliente`/`conto`/… senza vincoli).
> Dettagli su chiavi e relazioni nel [diagramma ER](./er-diagram.md).
