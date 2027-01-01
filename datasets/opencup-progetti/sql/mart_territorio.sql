-- mart_territorio — anagrafe OpenCUP per anno × regione × area × settore.
-- Mart leggero: una riga per combinazione, localizzazione unica per CUP
-- (come nel compose: preferita la riga italiana).

WITH loc AS (
    SELECT cup, stato, regione, provincia, comune, codice_comune
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY cup ORDER BY
                    CASE WHEN stato = 'ITALIA' THEN 0 ELSE 1 END,
                    comune, regione, provincia, codice_comune
            ) AS rn
        FROM read_parquet('{support.localizzazione.clean}')
    ) WHERE rn = 1
)
SELECT
    p.anno_decisione,
    COALESCE(l.regione, 'SCONOSCIUTA') AS regione,
    -- Ripartizioni ISTAT; stessa espressione in op-cup-lab/sql/clean.sql (test_classificazione_territoriale).
    CASE
        WHEN l.stato <> 'ITALIA' THEN 'ESTERO'
        WHEN l.regione IN ('PIEMONTE', 'VALLE D''AOSTA', 'LIGURIA', 'LOMBARDIA') THEN 'NORD-OVEST'
        WHEN l.regione IN ('TRENTINO-ALTO ADIGE', 'VENETO', 'FRIULI-VENEZIA GIULIA', 'EMILIA-ROMAGNA') THEN 'NORD-EST'
        WHEN l.regione IN ('TOSCANA', 'UMBRIA', 'MARCHE', 'LAZIO') THEN 'CENTRO'
        WHEN l.regione IN ('ABRUZZO', 'MOLISE', 'CAMPANIA', 'PUGLIA', 'BASILICATA', 'CALABRIA') THEN 'SUD'
        WHEN l.regione IN ('SICILIA', 'SARDEGNA') THEN 'ISOLE'
        WHEN l.stato = 'ITALIA' AND l.regione = 'TUTTE' THEN 'NAZIONALE'
        ELSE 'NON CLASSIFICATA'
    END AS area,
    COALESCE(p.settore_intervento, 'SCONOSCIUTO') AS settore_intervento,
    COUNT(*) AS n_cup,
    ROUND(SUM(COALESCE(p.costo_progetto, 0)) / 1e9, 3) AS costo_mld,
    ROUND(SUM(COALESCE(p.finanziamento_progetto, 0)) / 1e9, 3) AS finanziamento_mld,
    COUNT(*) FILTER (WHERE p.stato_progetto IN ('CHIUSO', 'ANNULLATO', 'REVOCATO')) AS n_chiusi,
    COUNT(*) FILTER (WHERE p.cup_master IS NOT NULL AND TRIM(p.cup_master) != '') AS n_sub_progetti
FROM clean_input p
LEFT JOIN loc l ON p.cup = l.cup
WHERE p.anno_decisione IS NOT NULL
GROUP BY 1, 2, 3, 4
ORDER BY 1 DESC, 5 DESC
