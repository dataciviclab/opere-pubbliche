# Note tecniche — op_cup_lab

## Composizione

- Compose mart-only (`raw.enabled: false`): legge come support
  `opencup_progetti.clean` (anagrafe + costi), `opencup_localizzazione.clean`,
  `opencup_fonti.clean`, `silos_infrastrutture.clean` e gli external PNRR,
  ANAC (cup/aggiudicazioni/quadro economico/SAL) e OpenCoesione.
- Clean: 1 riga per CUP (`cup` PK), ~12,2M righe, con metriche Lab
  (`anac_*`, `pnrr_*`, `coe_*`, `silos_*`) e copertura fonti.

## Mart

- `mart_territorio`: regione × area × settore × anno con copertura Lab.
- `mart_fonti`: settore × area (copertura fonti e finanziamenti).
- `mart_costi`: regione × area × settore (base/consuntivo ANAC appaiati,
  scostamento mediano, varianti).
- `mart_serie_anno`: serie annuale KPI complessivi e copertura Lab.
- `mart_stato`: anno × stato progetto con copertura Lab.
- Tutti i mart sono aggregati leggeri; il clean CUP-level resta la sorgente
  per analisi di dettaglio.

## Aree territoriali

`area` segue le cinque ripartizioni ISTAT, più tre voci che non sono territori:

| `area` | Contenuto | CUP | Costo (mld) |
|---|---|---|---|
| `NORD-OVEST` | Piemonte, Valle d'Aosta, Liguria, Lombardia | 2.799.200 | 825,76 |
| `NORD-EST` | Trentino-Alto Adige, Veneto, Friuli-Venezia Giulia, Emilia-Romagna | 3.460.258 | 795,69 |
| `CENTRO` | Toscana, Umbria, Marche, Lazio | 2.045.607 | 703,16 |
| `SUD` | Abruzzo, Molise, Campania, Puglia, Basilicata, Calabria | 2.587.256 | 1.281,83 |
| `ISOLE` | Sicilia, Sardegna | 1.256.984 | 522,69 |
| `NAZIONALE` | `stato = 'ITALIA'` e `regione = 'TUTTE'` | 81.345 | 168,55 |
| `ESTERO` | CUP con sole località estere (`regione` vale comunque `TUTTE`) | 14.533 | 9,93 |
| `NON CLASSIFICATA` | regione assente o non riconosciuta | 0 | 0 |

Conteggi del 28/12/2026 sui file OpenCUP scaricati quel giorno. Una regione
nuova o scritta diversamente finisce in `NON CLASSIFICATA` e fa fallire `make test`,
quindi blocca la pubblicazione: non entra in una ripartizione per esclusione.

**I valori non sono confrontabili con quelli pubblicati prima di questa
modifica**, che usavano `NORD` / `CENTRO` / `SUD+ISOLE`:

- il Friuli-Venezia Giulia era in `SUD+ISOLE` per una differenza di grafia
  (circa 504 mila CUP): ora è in `NORD-EST`;
- la Toscana passa da `NORD` a `CENTRO`, Abruzzo e Molise da `CENTRO` a `SUD`:
  `CENTRO` esiste prima e dopo ma indica regioni diverse;
- progetti nazionali ed esteri (circa 96 mila CUP) erano in `SUD+ISOLE`.

A parità di dati di ingresso cambiano solo `area` e la località scelta per i CUP
con più località; totale CUP (12.245.183), costo e finanziamento restano uguali.

La località di un CUP con più righe è la prima in ordine di `stato = 'ITALIA'`,
`comune`, `regione`, `provincia`, `codice_comune`. Prima l'ordine si fermava a
`comune` e a parità la scelta poteva cambiare da un run all'altro. È una regola di
riproducibilità, non di merito: per i CUP multiregione usare
`opencup_localizzazione`.

La stessa logica è in `datasets/opencup-progetti/sql/mart_territorio.sql`: vanno
modificate insieme (`tests/test_classificazione_territoriale.py`).

## Cautele

- `anac_importo_aggiudicato` somma `importo_aggiudicazione` ANAC: dal 2024 è
  quasi sempre la base d'asta (issue #40 appalti), non usarlo per trend.
- Per i costi usare `anac_importo_base`/`consuntivo` appaiati; NULL = dato
  assente, mai zero. Base >= 10 mld su un CIG esclusa dalle somme con flag.
- `flag_ombrello`: CUP con >= 50 CIG; `flag_sub_progetto`: `cup_master`
  valorizzato.
- La pipeline non ha un guardiano di freschezza su ANAC: `anac_data_ultima_agg`
  (nel clean e in `mart_territorio`) dice se la fonte a monte è ferma.
