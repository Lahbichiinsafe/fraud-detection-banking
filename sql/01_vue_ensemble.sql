-- 01 : Vue d'ensemble du dataset

----------------------------------------------------------------------------------------------
SELECT 
    (SELECT COUNT(*) FROM fait_transaction) AS nb_transactions,
    (SELECT COUNT(*) FROM dim_client)       AS nb_clients,
    (SELECT COUNT(*) FROM dim_marchand)     AS nb_marchands,
    (SELECT COUNT(*) FROM dim_temps)        AS nb_jours;


----------------------------------------------------------------------------------------------
SELECT 
    COUNT(*)                                                AS nb_transactions,
    SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END)             AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction;

----------------------------------------------------------------------------------------------
SELECT 
    canal,
    COUNT(*) AS nb_transactions,
    SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction
GROUP BY canal
ORDER BY taux_fraude_pct DESC;

----------------------------------------------------------------------------------------------
SELECT 
    type_transaction,
    COUNT(*) AS nb_transactions,
    SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct
FROM fait_transaction
GROUP BY type_transaction
ORDER BY taux_fraude_pct DESC;


----------------------------------------------------------------------------------------------
SELECT 
    est_fraude,
    COUNT(*)                       AS nb_transactions,
    ROUND(AVG(montant), 2)         AS montant_moyen,
    ROUND(MIN(montant), 2)         AS montant_min,
    ROUND(MAX(montant), 2)         AS montant_max,
    ROUND(
        CAST(PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY montant) AS NUMERIC),
        2
    ) AS montant_median
FROM fait_transaction
GROUP BY est_fraude;