-- mart_serie_anno — serie annuale dell'anagrafe OpenCUP.

SELECT
    p.anno_decisione,
    COUNT(*) AS n_cup,
    ROUND(SUM(COALESCE(p.costo_progetto, 0)) / 1e9, 3) AS costo_mld,
    ROUND(SUM(COALESCE(p.finanziamento_progetto, 0)) / 1e9, 3) AS finanziamento_mld,
    COUNT(*) FILTER (WHERE p.stato_progetto IN ('CHIUSO', 'ANNULLATO', 'REVOCATO')) AS n_chiusi,
    COUNT(*) FILTER (WHERE p.cup_master IS NOT NULL AND TRIM(p.cup_master) != '') AS n_sub_progetti
FROM clean_input p
WHERE p.anno_decisione IS NOT NULL
GROUP BY 1
ORDER BY 1
