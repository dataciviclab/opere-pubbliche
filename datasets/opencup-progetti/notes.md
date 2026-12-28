# Note tecniche — opencup_progetti

## Fonte

- Anagrafe OpenCUP (`opencup.gov.it`), ZIP CSV scaricato da
  `scripts/fetch_progetti.py` con cache persistente in
  `~/.cache/dataciviclab/opencup/` e verifica `zipfile.testzip()` prima del
  merge.
- Clean: 1 riga per CUP (`cup` PK), 12,2M righe nello snapshot 2026; campi
  anagrafici, stato, costi, settore, soggetto titolare. La localizzazione
  geografica arriva dal support `opencup_localizzazione`.

## Mart leggeri

- `mart_territorio`: anno decisione × regione × area × settore (`n_cup`,
  `costo_mld`, `finanziamento_mld`, `n_chiusi`, `n_sub_progetti`).
  `area`: ripartizioni ISTAT, `NAZIONALE`, `ESTERO`, `NON CLASSIFICATA`; valori e
  confronto con le vecchie aree in `compose/op-cup-lab/notes.md`.
- `mart_settori`: anno decisione × settore con costo medio e n_chiusi.
- `mart_stato`: anno decisione × stato progetto.
- `mart_serie_anno`: serie annuale complessiva.
- I vecchi `mart_progetti` e `mart_opencup` (copie pesanti a grano CUP) sono
  stati rimossi: `op-cup-lab` legge il clean come support e i consumer usano
  i mart aggregati.

## Cautele

- Localizzazione: un CUP può avere più righe; i mart scelgono una riga per CUP
  (preferita `stato = 'ITALIA'`, poi ordine alfabetico di `comune`, `regione`,
  `provincia`, `codice_comune`: stessa regola e stesse aree di `op_cup_lab`).
- `anno_decisione` può essere antecedente al 2017 (serie dal 1990); i mart
  escludono le righe con anno nullo.
- Il download pesa ~3 GB: la cache locale è necessaria per evitare di
  riscaricare a ogni run.
