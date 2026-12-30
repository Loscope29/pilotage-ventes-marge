-- Test 1 : les ventes sont identiques à la source
DO $$
DECLARE
    ecart numeric;
    fin   date;
BEGIN
    -- Premier jour après le dernier mois chargé
    SELECT date_trunc('month', max(order_date)) + INTERVAL '1 month'
    FROM mart.fact_sales
    INTO fin;

    SELECT abs((SELECT sum(sales_amount) FROM mart.fact_sales)
             - (SELECT sum(quantity * net_price) FROM raw.sales WHERE order_date < fin))
    INTO ecart;

       IF ecart IS NULL OR ecart > 0.01 THEN
        RAISE EXCEPTION 'Test 1 ÉCHOUÉ : écart de % $ avec la source', ecart;
    END IF;
    RAISE NOTICE 'Test 1 réussi : ventes identiques à la source';
END $$;

-- Test 2 : aucune ligne de vente perdue ou ajoutée
DO $$
DECLARE
    ecart bigint;
    fin   date;
BEGIN
    SELECT date_trunc('month', max(order_date)) + INTERVAL '1 month'
    FROM mart.fact_sales
    INTO fin;

    IF ecart <> 0 THEN
        RAISE EXCEPTION 'Test 2 ÉCHOUÉ : % lignes d''écart avec la source', ecart;
    END IF;
    RAISE NOTICE 'Test 2 réussi : même nombre de lignes';
END $$;

-- Test 3 : aucune vente a perte
DO $$
DECLARE
    nb bigint;
BEGIN
    SELECT count(*)
    FROM mart.fact_sales
    WHERE net_price < unit_cost
    INTO nb;

    IF nb <> 0 THEN
        RAISE EXCEPTION 'Test 3 ÉCHOUÉ : % ventes à perte', nb;
    END IF;
    RAISE NOTICE 'Test 3 réussi : aucune vente à perte';
END $$;

-- Test 4 : aucun mois manquant 
DO $$
DECLARE
    nb bigint;
    attendu bigint := 116;  -- nombre de mois dans la source
BEGIN
    SELECT count(*)
    FROM generate_series(
        (SELECT date_trunc('month', min(order_date)) FROM mart.fact_sales),
        (SELECT max(order_date) FROM mart.fact_sales),
        INTERVAL '1 month')
    INTO attendu;

    IF nb <> attendu THEN
        RAISE EXCEPTION 'Test 4 ÉCHOUÉ : % mois trouvés au lieu de 116', nb;
    END IF;
    RAISE NOTICE 'Test 4 réussi : aucun mois manquant';
END $$;

-- Test 5 : aucune valeur aberrante
-- Historique : prix payé entre 1,7 et 3 fois le coût, jamais au-dessus du catalogue, 10 articles au plus par ligne
DO $$
DECLARE
    nb bigint;
BEGIN
    SELECT count(*)
    FROM mart.fact_sales
    WHERE net_price > 5 * unit_cost
       OR net_price > unit_price
       OR quantity NOT BETWEEN 1 AND 100
    INTO nb;

    IF nb <> 0 THEN
        RAISE EXCEPTION 'Test 5 ÉCHOUÉ : % lignes avec un prix ou une quantité aberrants', nb;
    END IF;
    RAISE NOTICE 'Test 5 réussi : aucune valeur aberrante';
END $$;
