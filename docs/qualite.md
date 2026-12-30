# Qualité des données

**Conclusion :** les données sont utilisables. Aucune ligne n'a été supprimée ni corrigée. Trois points demandent une précaution : mai 2016 est incomplet, les prix sont déjà en dollars, et le statut de 59 magasins est vide.

**Source :** Contoso 1M, jeu d'exemple de Microsoft (licence MIT). 8 fichiers CSV, dont 980 666 commandes et 2 349 091 lignes de vente, du 18 mai 2016 au 31 décembre 2025.

## Points à traiter

| Constat | Risque | Décision |
|---|---|---|
| Mai 2016 commence le 18 | Fausser les comparaisons par mois ou par année | **Garder**, mais ne pas comparer mai 2016 ni l'année 2016 aux autres |
| Les prix sont en dollars, même pour les commandes en EUR, GBP, CAD ou AUD | Convertir une deuxième fois et fausser les ventes | **Ne pas appliquer** `exchange_rate` |
| Statut vide pour 59 magasins sur 74 | Oublier ces magasins dans un filtre | **Remplacer** par `Open` dans `mart.dim_store` (hypothèse : les autres statuts sont `Closed` et `Restructured`) |
| 2 596 lignes répètent un produit déjà présent dans la même commande | Les supprimer à tort comme des doublons | **Garder** : la clé est `order_key` + `line_number`, et elle est unique |

## Contrôles réussis

| Contrôle | Résultat |
|---|---|
| Lignes chargées = lignes des fichiers, pour les 8 tables | Aucun écart |
| Clés uniques : commandes, clients, magasins, produits | 0 doublon |
| Lignes sans commande ou sans produit, commandes sans client ou sans magasin | 0 |
| Livraisons antérieures à la commande | 0 |
| Commandes passées après la fermeture du magasin | 0 |
| Lignes vendues à perte | 0 (marge minimale : 40,6 %) |
| `orders` + `orderrows` comparés à `sales`, ligne par ligne | 0 différence |

À noter pour l'analyse : 1 434 492 lignes ont une remise (61,1 %), de 14 % au maximum.

## Totaux de référence

À retrouver à l'identique dans `mart.fact_sales` et dans Power BI :

| Mesure | Valeur |
|---|---|
| Lignes de vente | 2 349 091 |
| Ventes | 2 298 959 215,01 $ |
| Coût | 1 013 993 459,63 $ |
| Marge | 1 284 965 755,38 $ (55,9 %) |
| Remises | 144 610 327,27 $ |

## Reproduire les contrôles

La plupart sont dans [sql/02_qualite.sql](../sql/02_qualite.sql). Ces trois-là s'exécutent à part :

```sql
-- Devises : le ratio vaut 1,000 pour chaque devise, donc les prix sont déjà en dollars
SELECT o.currency_code, round(avg(r.unit_price / p.price), 3) AS ratio
FROM raw.orderrows r
JOIN raw.orders o  ON o.order_key = r.order_key
JOIN raw.product p ON p.product_key = r.product_key
WHERE o.order_date >= '2024-01-01'
GROUP BY o.currency_code;

-- Commandes après la fermeture du magasin : 0 attendu
SELECT count(*)
FROM raw.orders o
JOIN raw.store s ON s.store_key = o.store_key
WHERE o.order_date > s.close_date;

-- orders + orderrows comparés à sales : 0 attendu
SELECT count(*)
FROM raw.sales a
FULL JOIN raw.orderrows b ON b.order_key = a.order_key AND b.line_number = a.line_number
WHERE a.order_key IS NULL OR b.order_key IS NULL
   OR a.product_key <> b.product_key OR a.quantity   <> b.quantity
   OR a.unit_price  <> b.unit_price  OR a.net_price  <> b.net_price
   OR a.unit_cost   <> b.unit_cost;
```
