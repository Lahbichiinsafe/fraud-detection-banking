--Analyse 02 : Window functions

----------------------------------------------------------------------------------------------
SELECT 
    c.client_id,
    c.segment_client,
    c.ville,
    COUNT(*)                       AS nb_fraudes_subies,
    ROUND(SUM(t.montant), 2)       AS montant_fraude_total,
    ROUND(AVG(t.montant), 2)       AS montant_fraude_moyen
FROM fait_transaction t
JOIN dim_client c ON t.client_id = c.client_id
WHERE t.est_fraude = TRUE
GROUP BY c.client_id, c.segment_client, c.ville
ORDER BY montant_fraude_total DESC
LIMIT 10;

----------------------------------------------------------------------------------------------
SELECT 
    t.transaction_id,
    t.client_id,
    t.timestamp_transaction,
    t.montant,
    ROW_NUMBER() OVER (
        PARTITION BY t.client_id 
        ORDER BY t.timestamp_transaction
    ) AS rang_transaction_client,
    COUNT(*) OVER (PARTITION BY t.client_id) AS nb_total_transactions_client
FROM fait_transaction t
WHERE t.est_fraude = TRUE
ORDER BY t.client_id, t.timestamp_transaction
LIMIT 20;


----------------------------------------------------------------------------------------------
WITH stats_client AS (
    SELECT 
        client_id,
        AVG(montant)    AS montant_moyen_client,
        STDDEV(montant) AS ecart_type_client
    FROM fait_transaction
    GROUP BY client_id
)
SELECT 
    t.transaction_id,
    t.client_id,
    t.montant                                       AS montant_fraude,
    ROUND(s.montant_moyen_client::numeric, 2)       AS moyenne_habituelle,
    ROUND((t.montant - s.montant_moyen_client)::numeric, 2) AS ecart_absolu,
    CASE 
        WHEN s.ecart_type_client > 0 
        THEN ROUND(((t.montant - s.montant_moyen_client) / s.ecart_type_client)::numeric, 2)
        ELSE NULL
    END AS z_score
FROM fait_transaction t
JOIN stats_client s ON t.client_id = s.client_id
WHERE t.est_fraude = TRUE
ORDER BY ABS(t.montant - s.montant_moyen_client) DESC
LIMIT 15;


----------------------------------------------------------------------------------------------
SELECT 
    m.marchand_id,
    m.nom_marchand,
    m.categorie,
    COUNT(*)                                                       AS nb_transactions,
    SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END)                  AS nb_fraudes,
    ROUND(
        100.0 * SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END) / COUNT(*),
        3
    ) AS taux_fraude_pct,
    RANK() OVER (
        ORDER BY 100.0 * SUM(CASE WHEN t.est_fraude THEN 1 ELSE 0 END) / COUNT(*) DESC
    ) AS rang_taux_fraude
FROM fait_transaction t
JOIN dim_marchand m ON t.marchand_id = m.marchand_id
GROUP BY m.marchand_id, m.nom_marchand, m.categorie
HAVING COUNT(*) >= 100  -- on ne classe que les marchands avec un volume significatif
ORDER BY taux_fraude_pct DESC
LIMIT 15;