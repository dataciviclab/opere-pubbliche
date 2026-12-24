-- mart_territorio — anagrafe OpenCUP per anno × regione × settore.
-- Mart leggero: una riga per combinazione, localizzazione unica per CUP
-- (come nel compose: preferita la riga italiana).

WITH loc AS (
    SELECT cup, regione, provincia, comune
    FROM (
        SELECT *,
            ROW_NUMBER() OVER (
                PARTITION BY cup ORDER BY
                    CASE WHEN stato = 'ITALIA' THEN 0 ELSE 1 END,
                    comune
            ) AS rn
        FROM read_parquet('{support.localizzazione.clean}')
    ) WHERE rn = 1
)
SELECT
    p.anno_decisione,
    COALESCE(l.regione, 'SCONOSCIUTA') AS regione,
    CASE
        WHEN l.regione IN ('LOMBARDIA','PIEMONTE','VENETO','EMILIA-ROMAGNA','TOSCANA','LIGURIA',
                           'FRIULI VENEZIA GIULIA','TRENTINO-ALTO ADIGE','VALLE D''AOSTA') THEN 'NORD'
        WHEN l.regione IN ('LAZIO','MARCHE','UMBRIA','ABRUZZO','MOLISE') THEN 'CENTRO'
        ELSE 'SUD+ISOLE'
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
