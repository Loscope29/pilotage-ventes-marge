# Pourquoi la marge a-t-elle chuté d'un tiers ?

Analyse des ventes d'un distributeur, de la base SQL au tableau de bord Power BI. 2,3 millions de lignes de vente, de 2016 à 2025.

**Résultat :** entre 2023 et 2025, la marge passe de 251,3 à 168,1 M$ (−33,1 %), alors que le taux de marge reste stable à 56 %. **Les clients américains expliquent 76,3 % de la baisse des ventes** : ils passent de 3,45 à 2,58 commandes par an, alors que les autres clients commandent plus souvent qu'avant.

> Les données sont fictives : Contoso est un jeu d'exemple publié par Microsoft. Le projet montre une méthode, pas un gain réel.

![Clients et marchés](docs/captures/page3.png)

## Trois recommandations

| Constat | Action | Gain possible par an |
|---|---|---|
| Les Américains commandent 25,3 % moins souvent | Tester une relance des clients inactifs | 12,0 M$ de marge |
| TV and Video perd 57,1 % de ses quantités, à prix presque stables | Vérifier les stocks, la gamme et la concurrence, puis corriger | 10,2 M$ de marge |
| Computers baisse ses prix de 18,5 % et vend quand même 25,2 % d'articles en moins | Tester une hausse de 5 % sur quelques produits | 5,3 M$ de marge |

Ces gains sont des scénarios : ils ne s'additionnent pas et ne tiennent pas compte du coût des actions. Calculs et limites : [docs/recommandations.md](docs/recommandations.md).

## Le tableau de bord

| Page | Question |
|---|---|
| Vue d'ensemble | Comment évoluent les ventes et la marge ? |
| Produits | Vend-on moins, ou moins cher ? |
| Clients et marchés | D'où vient la baisse ? |

![Vue d'ensemble](docs/captures/page1.png)

![Produits](docs/captures/page2.png)

## La méthode

```
8 fichiers CSV → PostgreSQL (raw) → 12 contrôles qualité → schéma en étoile (mart) → analyse SQL → Power BI
```

- **Modèle :** 1 table de faits et 4 dimensions, avec clés primaires et étrangères. Une ligne de faits correspond à une ligne de commande.
- **Fiabilité :** les ventes et la marge du modèle sont égales à la source au centime près. Détails : [docs/qualite.md](docs/qualite.md).
- **Surveillance :** une commande charge un mois, exécute 5 tests et annule tout au premier échec, avec une alerte. 5 pannes provoquées sur 5 ont été détectées, en 0,3 à 10 secondes. Détails : [docs/monitoring.md](docs/monitoring.md).
- **Prix ou quantité :** les prix sont comparés produit par produit. Le prix moyen baisse de 19,0 %, mais seulement de 10,7 % à produits identiques : le reste vient de clients qui achètent des articles moins chers.

**Outils :** PostgreSQL 16, Docker, SQL, PowerShell, Power BI, DAX.

## Reproduire le projet

1. Télécharger [csv-1m.7z](https://github.com/sql-bi/Contoso-Data-Generator-V2-Data/releases/download/ready-to-use-data/csv-1m.7z) et l'extraire dans `data/raw/contoso`.
2. Lancer la base depuis le dossier du projet (PowerShell) :

```powershell
docker run -d --name contoso-pg -e POSTGRES_PASSWORD=<mot_de_passe> -e POSTGRES_DB=contoso -p 5433:5432 -v contoso_pg:/var/lib/postgresql/data -v "${PWD}/data/raw/contoso:/import:ro" postgres:16-alpine
```

3. Exécuter les 4 scripts dans l'ordre (environ 40 secondes) :

```powershell
docker cp sql contoso-pg:/tmp/sql
foreach ($f in "01_raw", "02_qualite", "03_modele", "04_analyse") {
    docker exec contoso-pg psql -U postgres -d contoso -v ON_ERROR_STOP=1 -f "/tmp/sql/$f.sql"
}
```

4. Recharger un mois, avec les tests et l'alerte :

```powershell
.\lancer.ps1 -Mois 2025-12-01
```

5. Ouvrir `powerbi/ventes-marge.pbix` et actualiser (serveur `localhost:5433`, base `contoso`).

## Limites et suite

- Les données montrent ce qui a baissé, pas pourquoi : il manque les stocks, les prix des concurrents et les dépenses marketing.
- Le projet tourne sur un seul ordinateur. Le chargement se lance avec une commande, sans planification, et Power BI s'actualise à la main.
