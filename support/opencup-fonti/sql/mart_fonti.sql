-- mart_fonti — copertura finanziaria dei CUP per tipo di fonte.
-- Lookup compatto: sostituisce la copia pass-through del clean.

SELECT
    COALESCE(copertura_finanziaria, 'NON SPECIFICATA') AS copertura_finanziaria,
    COALESCE(codice_copertura, 'N/D') AS codice_copertura,
    COUNT(DISTINCT cup) AS n_cup,
    COUNT(*) AS n_righe
FROM clean_input
GROUP BY 1, 2
ORDER BY n_cup DESC
