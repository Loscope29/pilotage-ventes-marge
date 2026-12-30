-- Question 1 : comment évoluent les ventes et la marge par année ?
SELECT d.year,
        round(SUM(f.sales_amount), 0) AS ventes,
        round(SUM(f.margin_amount), 0) AS marge,
        round(100.0 * SUM(f.margin_amount) / SUM(f.sales_amount), 1) AS marge_pct,
        SUM(f.quantity) AS quantite,
        round(SUM(f.sales_amount) / SUM(f.quantity), 2) AS prix_moyen
FROM mart.fact_sales f
JOIN mart.dim_date d ON d.date = f.order_date
GROUP BY d.year
ORDER BY d.year;
-- Conclusion : entre 2023 et 2025, les ventes baissent de 33,3 % et la marge de 33,1 % (-83,2 M$).
-- Le taux de marge reste stable, autour de 56 %. La baisse vient à la fois de la quantité (-17,6 %)
-- et du prix moyen (-19,0 %). Il reste à savoir si ce sont les prix qui baissent
-- ou les clients qui achètent des produits moins chers (voir question 5).

-- Question 2 : quelles catégories expliquent la baisse entre 2023 et 2025 ?

SELECT p.category_name,
        round(SUM(f.sales_amount) FILTER (WHERE d.year = 2023), 0) AS ventes_2023,
        round(SUM(f.sales_amount) FILTER (WHERE d.year = 2025), 0) AS ventes_2025,
        round(SUM(f.sales_amount) FILTER (WHERE d.year = 2025) - SUM(f.sales_amount) FILTER (WHERE d.year = 2023), 0) AS ecart,
        SUM(f.quantity) FILTER (WHERE d.year = 2023) AS quantite_2023,
        SUM(f.quantity) FILTER (WHERE d.year = 2025) AS quantite_2025
    FROM mart.fact_sales f
    JOIN mart.dim_product p ON p.product_key = f.product_key
    JOIN mart.dim_date d ON d.date = f.order_date
GROUP BY p.category_name
ORDER BY ecart;
-- Conclusion : 5 catégories sur 8 reculent. Computers perd le plus (-73,4 M$), devant TV and Video (-32,2 M$).
-- Audio, Cameras and camcorders et Games and Toys progressent, mais de 2,5 M$ seulement au total.

-- Question 3 : quelle part de la baisse totale représente chaque catégorie ?

WITH ecarts AS (
    SELECT p.category_name,
       round(SUM(f.sales_amount) FILTER (WHERE d.year = 2025) - SUM(f.sales_amount) FILTER (WHERE d.year = 2023), 0) AS ecart
FROM mart.fact_sales f
JOIN mart.dim_product p ON p.product_key = f.product_key
JOIN mart.dim_date d ON d.date = f.order_date
GROUP BY p.category_name
)
SELECT category_name,
        round(ecart, 0) AS ecart,
        round(100.0 * ecart / NULLIF(SUM(ecart) OVER (), 0), 1) AS part_de_la_baisse
FROM ecarts
ORDER BY ecart;
-- Conclusion : Computers explique 49,1 % de la baisse. Avec TV and Video, Cell phones et Home Appliances,
-- on atteint environ 98 %. La baisse est donc concentrée sur 4 catégories.

-- Question 4 : Les categories qui perdent le pls sont-elles plutot cheres ou pas chères ?
SELECT p.category_name,
       round(SUM(f.sales_amount) FILTER (WHERE d.year = 2025) - SUM(f.sales_amount) FILTER (WHERE d.year = 2023), 0) AS ecart,
       round(100.0 * (SUM(f.sales_amount) FILTER (WHERE d.year = 2025) - SUM(f.sales_amount) FILTER (WHERE d.year = 2023)) / NULLIF(SUM(f.sales_amount) FILTER (WHERE d.year = 2023), 0), 1) AS evolution_pct,
       round(SUM(f.sales_amount) FILTER (WHERE d.year = 2023) / NULLIF(SUM(f.quantity) FILTER (WHERE d.year = 2023), 0), 2) AS prix_moyen_2023,
       round(SUM(f.sales_amount) FILTER (WHERE d.year = 2025) / NULLIF(SUM(f.quantity) FILTER (WHERE d.year = 2025), 0), 2) AS prix_moyen_2025
FROM mart.fact_sales f
JOIN mart.dim_product p ON p.product_key = f.product_key
JOIN mart.dim_date d ON d.date = f.order_date
GROUP BY p.category_name
ORDER BY evolution_pct DESC;
-- Conclusion : 3 des 4 catégories qui perdent le plus sont chères : plus de 480 $ par article en 2023,
-- contre 303 $ en moyenne. Deux exceptions : Cell phones recule malgré un prix moyen de 227 $,
-- et Cameras and camcorders progresse (+5,4 %) malgré un prix moyen de 371 $.

-- Question 5 : la baisse vient-elle des quantités ou des prix ?
WITH produits AS (
    SELECT p.category_name,
           f.product_key,
           sum(f.sales_amount) FILTER (WHERE d.year = 2023) AS ventes_2023,
           sum(f.sales_amount) FILTER (WHERE d.year = 2025) AS ventes_2025,
           sum(f.quantity) FILTER (WHERE d.year = 2023) AS quantite_2023,
           sum(f.quantity) FILTER (WHERE d.year = 2025) AS quantite_2025
    FROM mart.fact_sales f
    JOIN mart.dim_product p ON p.product_key = f.product_key
    JOIN mart.dim_date d    ON d.date = f.order_date
    GROUP BY p.category_name, f.product_key
)
SELECT category_name,
       round(100.0 * (sum(quantite_2025) / sum(quantite_2023) - 1), 1) AS evolution_quantite_pct,
       round(100.0 * (sum(ventes_2025)
             / sum(quantite_2025 * ventes_2023 / quantite_2023) - 1), 1) AS evolution_prix_pct
FROM produits
GROUP BY category_name
ORDER BY evolution_quantite_pct;
-- Conclusion : Computers et TV and Video expliquent 70,6 % de la baisse, mais pour des raisons différentes.
-- Computers : les quantités (-25,2 %) et les prix (-18,5 %) baissent ensemble. Baisser encore les prix serait donc risqué.
-- TV and Video : les quantités chutent (-57,1 %) alors que les prix montent peu (+2,4 %). Le prix n'explique sans doute
-- pas cette chute : il faut vérifier les stocks, la gamme et la concurrence.
-- Limite : ces données montrent ce qui a baissé, pas pourquoi.

-- Question 6: moins de clients ou clients qui achètent moins ?
SELECT d.year,
       count(DISTINCT f.order_key)  AS commandes,
       count(DISTINCT f.customer_key) AS clients,
       round(1.0 * count(DISTINCT f.order_key) / NULLIF(count(DISTINCT f.customer_key), 0), 2) AS commandes_par_client,
       round(1.0 * sum(f.quantity) / NULLIF(count(DISTINCT f.order_key), 0), 2) AS articles_par_commande
FROM mart.fact_sales f
JOIN mart.dim_date d ON d.date = f.order_date
WHERE d.year >= 2022
GROUP BY d.year
ORDER BY d.year;
-- Conclusion : entre 2023 et 2025, le nombre de clients baisse de 8,3 % et les commandes par client de 10,1 %,
-- mais le nombre d'articles par commande reste stable (7,56 puis 7,55). Le problème est donc avant la commande :
-- moins de clients, et ils reviennent moins souvent. Action à étudier : la fidélisation.

-- Question 7 : où se situe la baisse ?
WITH pays AS (
    SELECT s.country_name,
           sum(f.sales_amount) FILTER (WHERE d.year = 2023) AS ventes_2023,
           sum(f.sales_amount) FILTER (WHERE d.year = 2025) AS ventes_2025
    FROM mart.fact_sales f
    JOIN mart.dim_store s ON s.store_key = f.store_key
    JOIN mart.dim_date d  ON d.date = f.order_date
    GROUP BY s.country_name
)
SELECT country_name,
       round(ventes_2023, 0)               AS ventes_2023,
       round(ventes_2025, 0)               AS ventes_2025,
       round(ventes_2025 - ventes_2023, 0) AS ecart,
       round(100.0 * (ventes_2025 / ventes_2023 - 1), 1) AS evolution_pct,
       round(100.0 * (ventes_2025 - ventes_2023)
             / NULLIF(SUM(ventes_2025 - ventes_2023) OVER (), 0), 1) AS part_baisse_pct
FROM pays
ORDER BY ecart;
-- Conclusion : le site web (52,3 %) et les magasins américains (36,1 %) expliquent ensemble 88,4 % de la baisse.
-- Les magasins américains chutent le plus fort (-49,2 %). Attention : Online n'est pas un pays, c'est le site web.
-- Il faut donc regarder où habitent ses clients (question 8).

-- Question 8 : quels pays expliquent la baisse, selon le pays du client (magasins et site web réunis) ?
WITH pays AS (
    SELECT c.country_full AS country_name,
           sum(f.sales_amount) FILTER (WHERE d.year = 2023) AS ventes_2023,
           sum(f.sales_amount) FILTER (WHERE d.year = 2025) AS ventes_2025
    FROM mart.fact_sales f
    JOIN mart.dim_store s ON s.store_key = f.store_key
    JOIN mart.dim_date d  ON d.date = f.order_date
    JOIN mart.dim_customer c ON c.customer_key = f.customer_key
    GROUP BY c.country_full
)
SELECT country_name,
       round(ventes_2023, 0)               AS ventes_2023,
       round(ventes_2025, 0)               AS ventes_2025,
       round(ventes_2025 - ventes_2023, 0) AS ecart,
       round(100.0 * (ventes_2025 / ventes_2023 - 1), 1) AS evolution_pct,
       round(100.0 * (ventes_2025 - ventes_2023)
             / NULLIF(SUM(ventes_2025 - ventes_2023) OVER (), 0), 1) AS part_baisse_pct
FROM pays
ORDER BY ecart;
-- Conclusion : les clients américains expliquent 76,3 % de la baisse. Leurs achats reculent de 47,5 %,
-- de 240,4 à 126,3 M$. Le Royaume-Uni recule aussi nettement (-35,4 %), mais ne pèse que 9,0 % de la baisse.
-- Le problème vient donc surtout du marché américain, en magasin comme en ligne, et non du site web seul.
