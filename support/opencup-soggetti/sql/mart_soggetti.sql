-- mart_soggetti — sintesi dei soggetti per categoria e area.
-- Sostituisce la copia pass-through del clean.

SELECT
    COALESCE(categoria_soggetto, 'N/D') AS categoria_soggetto,
    COALESCE(area_soggetto, 'N/D') AS area_soggetto,
    COUNT(DISTINCT soggetto_titolare) AS n_soggetti_titolari,
    COUNT(DISTINCT piva_codfiscale_sog_titolare) AS n_piva_distinte,
    COUNT(DISTINCT soggetto_richiedente) AS n_richiedenti
FROM clean_input
GROUP BY 1, 2
ORDER BY n_soggetti_titolari DESC
