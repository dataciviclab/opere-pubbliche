-- mart_localizzazione — conteggio CUP per comune (lookup geografico leggero).
-- Sostituisce la copia pass-through del clean; il clean resta per i join CUP.

SELECT
    COALESCE(regione, 'N/D') AS regione,
    COALESCE(provincia, 'N/D') AS provincia,
    COALESCE(comune, 'N/D') AS comune,
    COALESCE(codice_comune, 'N/D') AS codice_comune,
    COUNT(DISTINCT cup) AS n_cup,
    COUNT(*) AS n_localizzazioni
FROM clean_input
GROUP BY 1, 2, 3, 4
ORDER BY n_cup DESC
