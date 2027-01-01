# Note tecniche — opencup_localizzazione

## Fonte

- Export OpenCUP `OpendataLocalizzazione.zip` (CSV `;`, header) letto con
  `http_file` + `unzip_first_csv`: una riga per CUP × localizzazione.
- Il clean conserva `stato` (= `ITALIA` per le localizzazioni italiane, oppure
  nazione estera) e i codici regione/provincia/comune; chiave clean
  `[cup, codice_stato, codice_regione, codice_provincia, codice_comune]`.

## Mart

- `mart_localizzazione` è un lookup aggregato per comune (`n_cup`,
  `n_localizzazioni`); non è una copia del clean.
- Il clean è consumato da `opencup_progetti`/`op-cup-lab` e dal compose
  esterno `open-pnrr/pinqua` (`layer: clean`).

## Cautele

- Un CUP può avere più localizzazioni: per analisi per CUP scegliere una riga
  (il compose preferisce `stato = 'ITALIA'` e ordina per comune) o aggregare
  `n_cup` distinti.
