-- mart_stato — anagrafe OpenCUP per anno × stato progetto.

SELECT
    p.anno_decisione,
    COALESCE(p.stato_progetto, 'SCONOSCIUTO') AS stato_progetto,
    COUNT(*) AS n_cup,
    ROUND(SUM(COALESCE(p.costo_progetto, 0)) / 1e9, 3) AS costo_mld,
    ROUND(SUM(COALESCE(p.finanziamento_progetto, 0)) / 1e9, 3) AS finanziamento_mld
FROM clean_input p
WHERE p.anno_decisione IS NOT NULL
GROUP BY 1, 2
ORDER BY 1 DESC, 3 DESC
