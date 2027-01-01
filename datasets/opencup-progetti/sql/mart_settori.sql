-- mart_settori — anagrafe OpenCUP per anno × settore.

SELECT
    p.anno_decisione,
    COALESCE(p.settore_intervento, 'SCONOSCIUTO') AS settore_intervento,
    COUNT(*) AS n_cup,
    ROUND(SUM(COALESCE(p.costo_progetto, 0)) / 1e9, 3) AS costo_mld,
    ROUND(SUM(COALESCE(p.finanziamento_progetto, 0)) / 1e9, 3) AS finanziamento_mld,
    ROUND(AVG(p.costo_progetto) / 1e6, 1) AS costo_medio_mln,
    COUNT(*) FILTER (WHERE p.stato_progetto IN ('CHIUSO', 'ANNULLATO', 'REVOCATO')) AS n_chiusi
FROM clean_input p
WHERE p.anno_decisione IS NOT NULL
GROUP BY 1, 2
ORDER BY 1 DESC, 3 DESC
