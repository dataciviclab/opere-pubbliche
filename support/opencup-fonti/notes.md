# Note tecniche — opencup_fonti

## Fonte

- Export OpenCUP `OpendataFontiCopertura.zip` (CSV `;`, header) letto con
  `http_file` + `unzip_first_csv`: una riga per CUP × fonte di copertura.
- Chiave clean: `[cup, codice_copertura]`; `copertura_finanziaria` è il tipo
  (STATALE, REGIONALE, COMUNITARIA, PRIVATA, …).

## Qualità e cautele

- Il clean scarta le 15 righe senza `codice_copertura` (righe vuote di fonte).
- `mart_fonti` è un lookup leggero per tipo di fonte (`n_cup`, `n_righe`), non
  una copia del clean: i mart analitici per settore/area vivono in
  `op_cup_lab`.
- Support dichiarato anche da `opencup_progetti`/`op-cup-lab`; il clean resta
  la sorgente per i join a grano CUP.
