CREATE TABLE IF NOT EXISTS mart.suivi_chargements (
    mois       date PRIMARY KEY,
    lignes     bigint NOT NULL CONSTRAINT mois_non_vide CHECK (lignes > 0),
    ventes     numeric,
    charge_le  timestamptz NOT NULL DEFAULT now()
);

BEGIN;

-- 1. Supprimer le mois s'il est déjà chargé
DELETE FROM mart.fact_sales
WHERE order_date >= :'mois'::date
  AND order_date <  :'mois'::date + INTERVAL '1 month';

-- 2. Charger le mois
INSERT INTO mart.fact_sales (
    order_key, line_number, order_date, delivery_date, customer_key,
    store_key, product_key, quantity, unit_price, net_price, unit_cost,
    sales_amount, cost_amount, margin_amount, discount_amount)
SELECT o.order_key, r.line_number, o.order_date, o.delivery_date, o.customer_key,
       o.store_key, r.product_key, r.quantity, r.unit_price, r.net_price, r.unit_cost,
       r.quantity * r.net_price                  AS sales_amount,
       r.quantity * r.unit_cost                  AS cost_amount,
       r.quantity * (r.net_price - r.unit_cost)  AS margin_amount,
       r.quantity * (r.unit_price - r.net_price) AS discount_amount
FROM raw.orderrows r
JOIN raw.orders o ON o.order_key = r.order_key
WHERE o.order_date >= :'mois'::date
  AND o.order_date < :'mois'::date + INTERVAL '1 month';

-- 3. Noter le chargement
INSERT INTO mart.suivi_chargements (mois, lignes, ventes)
SELECT :'mois'::date, count(*), sum(sales_amount)
FROM mart.fact_sales
WHERE order_date >= :'mois'::date
  AND order_date < :'mois'::date + INTERVAL '1 month'
ON CONFLICT (mois) DO UPDATE
SET lignes = EXCLUDED.lignes, ventes = EXCLUDED.ventes, charge_le = now();

-- 4. Tester avant d'enregistrer : un test en échec annule tout le chargement
\ir 05_tests.sql

COMMIT;
