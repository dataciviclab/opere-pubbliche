# Note tecniche — opencup_soggetti

## Fonte

- Export OpenCUP `OpendataSoggetti.zip` (CSV `;`, header) letto con
  `http_file` + `unzip_first_csv`: anagrafiche dei soggetti titolari e
  richiedenti dei CUP.
- Il clean deduplica le righe identiche (`SELECT DISTINCT`): 7 righe duplicate
  nello snapshot verificato.

## Chiave e qualità

- Nessuna chiave naturale: la PK del clean copre tutte le colonne (unicità
  della riga completa). `soggetto_titolare` / `piva_...` possono valere
  `soggetto privato` o `**********` (oscuramento privacy della fonte).
- `mart_soggetti` aggrega per `categoria_soggetto × area_soggetto`
  (`n_soggetti_titolari`, `n_piva_distinte`, `n_richiedenti`), sostituendo la
  copia pass-through del clean.

## Uso

- Il support non è ancora collegato a `op_cup_lab`; `opencup_progetti` espone
  già `soggetto_titolare`/`piva_soggetto_titolare` per il join a grano CUP.
