# Note tecniche — op_cup_lab

## Composizione

- Compose mart-only (`raw.enabled: false`): legge come support
  `opencup_progetti.clean` (anagrafe + costi), `opencup_localizzazione.clean`,
  `opencup_fonti.clean`, `silos_infrastrutture.mart` e gli external PNRR,
  ANAC (cup/aggiudicazioni/quadro economico/SAL) e OpenCoesione.
- Clean: 1 riga per CUP (`cup` PK), ~12,16M righe, con metriche Lab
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

## Cautele

- `anac_importo_aggiudicato` somma `importo_aggiudicazione` ANAC: dal 2024 è
  quasi sempre la base d'asta (issue #40 appalti), non usarlo per trend.
- Per i costi usare `anac_importo_base`/`consuntivo` appaiati; NULL = dato
  assente, mai zero. Base >= 10 mld su un CIG esclusa dalle somme con flag.
- `flag_ombrello`: CUP con >= 50 CIG; `flag_sub_progetto`: `cup_master`
  valorizzato.
- La pipeline non ha un guardiano di freschezza su ANAC: `anac_data_ultima_agg`
  (nel clean e in `mart_territorio`) dice se la fonte a monte è ferma.
