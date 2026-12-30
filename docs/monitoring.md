# Chargement mensuel et surveillance

**En bref :** une seule commande charge un mois, le teste, puis l'enregistre. En cas de problème, rien n'est enregistré et une alerte s'affiche. Les 5 pannes provoquées ont été détectées, sans fausse alerte et sans abîmer les données.

## Lancer un chargement

```powershell
.\lancer.ps1 -Mois 2025-12-01
```

1. Le mois est supprimé puis rechargé : relancer la même commande ne crée pas de doublons.
2. Les 5 tests s'exécutent **avant** l'enregistrement. Un seul échec annule tout, et les données précédentes restent en place.
3. Le résultat est écrit dans `logs/pipeline.log`. En cas d'échec, une fenêtre donne la cause.

Durée : 10 à 12 secondes. Si le chargement échoue, ne pas actualiser Power BI, corriger la cause, puis relancer.

## Ce qui est contrôlé

| Contrôle | Problème visé |
|---|---|
| Test 1 : ventes égales à la source, à 0,01 $ près | Montant perdu ou mal calculé |
| Test 2 : même nombre de lignes que la source | Lignes perdues ou en trop |
| Test 3 : aucune vente sous le coût | Prix faux |
| Test 4 : aucun mois manquant entre le premier et le dernier | Trou dans l'historique |
| Test 5 : prix et quantités plausibles | Erreur de saisie ou d'unité |
| Le mois chargé n'est pas vide | Fichier vide ou jamais arrivé |
| Clé primaire `order_key` + `line_number` | Doublons |

Seuils du test 5 : prix payé de 5 fois le coût au plus et jamais au-dessus du catalogue, 1 à 100 articles par ligne. Dans l'historique, le prix payé va de 1,7 à 3 fois le coût, avec 10 articles au plus.

## Cinq pannes provoquées

Essai du 30 décembre 2026, sur une copie de la base :

| Panne | Bloquée par | Détectée en | Données |
|---|---|---|---|
| Base inaccessible | Connexion | 0,3 s | Intactes |
| Colonne renommée dans la source | Chargement | 0,6 s | Intactes |
| Mois envoyé deux fois | Clé primaire | 1,6 s | Intactes |
| Mois vide | Règle « mois non vide » | 0,8 s | Intactes |
| Un prix multiplié par 100 | Test 5 | 10,1 s | Intactes |

Un chargement normal, avant et après ces pannes, a réussi. Les délais sont comptés depuis le lancement de la commande.

Pour refaire l'essai (environ 1 minute, avec Power BI fermé) : `.\tests\pannes.ps1`

## Incident : deux contrôles rassuraient à tort

Trouvé pendant la mise au point, le 30 décembre 2026.

| | Mois manquant | Mois vide |
|---|---|---|
| **Constat** | Mars 2025 supprimé, et le test 4 affichait « réussi » | Janvier 2026, sans aucune vente, passait tous les tests |
| **Cause** | Une variable restait vide : en SQL, comparer `NULL` à un nombre ne déclenche jamais l'erreur | Les tests s'arrêtaient au dernier mois présent |
| **Correction** | Variable calculée, puis test vérifié en supprimant un mois | Règle qui refuse un mois sans ligne |

Aucune donnée n'a été touchée. **Leçon :** après chaque modification d'un test, provoquer la panne qu'il doit détecter.

## Limites

- Tout tourne sur un seul ordinateur, avec des données fictives. Les mois sont rejoués à partir d'un historique complet.
- La commande se lance à la main : si personne ne la lance, aucune alerte ne part.
- L'alerte est une fenêtre Windows. En entreprise, ce serait un e-mail ou un message Teams.
- Power BI s'actualise à la main, en moins d'une minute.
- Une erreur plausible présente dans la source, par exemple un prix faux de 10 %, ne serait pas détectée.
