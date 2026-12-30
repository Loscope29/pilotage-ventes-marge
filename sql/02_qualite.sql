-- Contrôle 1 : une commande = une seule ligne dans orders
SELECT count(*)                  AS lignes,
       count(DISTINCT order_key) AS commandes
FROM raw.orders;

-- Contrôle 2 : chaque client apparaît une seule fois
SELECT count(*) AS lignes,
       count(DISTINCT customer_key) AS clients
FROM raw.customer;

-- Contrôle 3 : chaque magasin apparaît une seule fois
SELECT count(*) AS lignes,
       count(DISTINCT store_key) AS magasins
FROM raw.store;

-- Contrôle 4 : chaque produit apparaît une seule fois
SELECT count(*) AS lignes,
       count(DISTINCT product_key) AS produits  
FROM raw.product;  

-- Contrôle 5 : lignes de vente dont la commande n'existe pas
SELECT count(*) AS lignes_sans_commande
FROM raw.orderrows r
LEFT JOIN raw.orders o ON o.order_key = r.order_key
WHERE o.order_key IS NULL;

-- Contrôle 6 : commandes dont le client n'existe pas
SELECT count(*) AS commandes_sans_client
FROM raw.orders o
LEFT JOIN raw.customer c ON c.customer_key = o.customer_key
WHERE c.customer_key IS NULL;

-- Contrôle 7 : commandes dont le magasin n'existe pas
SELECT count(*) AS commandes_sans_magasin
FROM raw.orders o
LEFT JOIN raw.store s ON s.store_key = o.store_key
WHERE s.store_key IS NULL;

-- Contrôle 8 : lignes de vente dont le produit n'existe pas
SELECT count(*) AS lignes_sans_produit
FROM raw.orderrows r
LEFT JOIN raw.product p ON p.product_key = r.product_key
WHERE p.product_key IS NULL;

-- contrôle 9 : premiere et dernière date de commande
SELECT MIN(order_date) AS premiere_date,
         MAX(order_date) AS derniere_date
FROM raw.orders;

-- Contrôle 10 : commandes livrées avant la date de commande
SELECT count(*) AS commandes_livrees_avant_commande
FROM raw.orders o
WHERE o.delivery_date < o.order_date;

-- Contrôle 11 : lignes vendues à perte (prix net inférieur au coût)
SELECT count(*) AS lignes_a_perte
FROM raw.orderrows
WHERE net_price < unit_cost;

-- Contrôle 12 : lignes vendues avec une remise (prix net inférieur au prix catalogue)
SELECT count(*)                                                                AS lignes,
       count(*) FILTER (WHERE net_price < unit_price)                          AS lignes_avec_remise,
       round(100.0 * count(*) FILTER (WHERE net_price < unit_price) / count(*), 1) AS pct_avec_remise
FROM raw.orderrows;
