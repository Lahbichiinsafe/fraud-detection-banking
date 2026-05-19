-- Analyse 03 : Patterns temporels & comportementaux

SELECT 
    EXTRACT(HOUR FROM timestamp_transaction)::INT AS heure,
    COUNT(*)                                       AS nb_transactions,
    SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END)    AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction
GROUP BY heure
ORDER BY heure;



-------------------------------------------------------------------------------
SELECT 
    d.jour_semaine,
    d.est_weekend,
    COUNT(*) AS nb_transactions,
    SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END) AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction t
JOIN dim_temps d ON t.date_id = d.date_id
GROUP BY d.jour_semaine, d.est_weekend
ORDER BY taux_fraude_pct DESC;


-----------------------------------------------------------------------------
SELECT 
    d.mois,
    COUNT(*) AS nb_transactions,
    SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END) AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction t
JOIN dim_temps d ON t.date_id = d.date_id
GROUP BY d.mois
ORDER BY d.mois;


-----------------------------------------------------------------------------
SELECT 
    EXTRACT(HOUR FROM timestamp_transaction)::INT AS heure,
    canal,
    COUNT(*) AS nb_transactions,
    SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction
GROUP BY heure, canal
HAVING COUNT(*) >= 500
ORDER BY taux_fraude_pct DESC
LIMIT 10;