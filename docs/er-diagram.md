# Diagramma ER — Database `banca`

Schema delle 5 tabelle sorgente da cui viene derivata la vista
[`DATI_DENORMALIZZATI_BANCA`](./data-dictionary.md).

```mermaid
erDiagram
    cliente ||--o{ conto : "possiede"
    tipo_conto ||--o{ conto : "classifica"
    conto ||--o{ transazioni : "registra"
    tipo_transazione ||--o{ transazioni : "tipizza"

    cliente {
        int id_cliente PK
        text nome
        text cognome
        date data_nascita
    }
    conto {
        int id_conto PK
        int id_cliente FK
        int id_tipo_conto FK
    }
    tipo_conto {
        int id_tipo_conto PK
        text desc_tipo_conto
    }
    tipo_transazione {
        int id_tipo_transazione PK
        text desc_tipo_trans
        text segno
    }
    transazioni {
        date data
        int id_conto FK
        int id_tipo_trans FK
        double importo
    }
```

## Relazioni

| Da | A | Cardinalità | Significato |
|---|---|---|---|
| `cliente` | `conto` | 1 : N | un cliente possiede zero o più conti |
| `tipo_conto` | `conto` | 1 : N | ogni conto ha una tipologia (Base, Business, Privati, Famiglie) |
| `conto` | `transazioni` | 1 : N | su un conto avvengono zero o più transazioni |
| `tipo_transazione` | `transazioni` | 1 : N | ogni transazione ha un tipo, con `segno` `+` (entrata) o `-` (uscita) |

## Nota sulle chiavi

Il dump di partenza è **privo di vincoli**: nessuna `PRIMARY KEY` né `FOREIGN KEY`
dichiarata. Le chiavi indicate qui (PK/FK) sono quindi **logiche**, desunte dalla
semantica dei dati e dai `JOIN` della vista.

I vincoli vengono aggiunti esplicitamente nella sezione di *tuning* dello script
[`../profession_ai_data_engineering_progetto3.sql`](../profession_ai_data_engineering_progetto3.sql)
(PK, FK e indici), dove si dimostra il loro impatto sulle performance della query
(da ~1,55 s a ~120 ms), per poi ripristinare lo schema originale.

## Valori di riferimento

**`tipo_conto.desc_tipo_conto`**: `Conto Base`, `Conto Business`, `Conto Privati`, `Conto Famiglie`.

**`tipo_transazione.segno`**: `+` (entrata, es. Stipendio, Pensione, Dividendi) · `-` (uscita, es. acquisti).
