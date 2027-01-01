-- mart_stato.sql — CUP per anno di decisione × stato progetto.
-- Una riga per combinazione; include la copertura delle fonti Lab.

SELECT
    anno_decisione,
    COALESCE(stato_progetto, 'SCONOSCIUTO') AS stato_progetto,
    COUNT(*) AS n_cup,
    ROUND(SUM(COALESCE(costo_progetto, 0)) / 1e9, 3) AS costo_mld,
    ROUND(SUM(COALESCE(finanziamento_progetto, 0)) / 1e9, 3) AS finanziamento_mld,
    SUM(CASE WHEN con_almeno_una_fonte_lab THEN 1 ELSE 0 END) AS n_con_fonte_lab,
    SUM(CASE WHEN anac_n_cig > 0 THEN 1 ELSE 0 END) AS n_con_anac,
    SUM(CASE WHEN pnrr_fin_pnrr > 0 THEN 1 ELSE 0 END) AS n_con_pnrr,
    SUM(CASE WHEN coe_n_progetti > 0 THEN 1 ELSE 0 END) AS n_con_coesione
FROM clean_input
WHERE anno_decisione IS NOT NULL
GROUP BY 1, 2
ORDER BY 1 DESC, 3 DESC
