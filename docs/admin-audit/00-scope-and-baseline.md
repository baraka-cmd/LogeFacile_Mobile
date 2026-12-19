# Phase 0 — Baseline et périmètre de l'audit administratif Mobile

**État :** audit en cours — baseline Git établie, audit non terminé.  
**Règle :** aucune modification du code applicatif et aucun merge dans main pendant la Phase 0.

## Dépôt et références vérifiées

- Dépôt : https://github.com/baraka-cmd/LogeFacile_Mobile
- Branche par défaut GitHub : `logefacile-phase-1`
- Branche `main` observée : `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`
- Branche par défaut observée : `47d8cf366fcc25e82b891e8393eb53afe9e42fbc`
- Release historique : `7a503550605c055e1e153898cbc353e95eb5dc73`
- Branche d'audit créée : `audit/admin-phase-0`, à partir de `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.

## Divergences à résoudre

La comparaison de `main` avec `logefacile-phase-1` montre une divergence : la branche par défaut possède un commit propre et `main` en possède sept propres depuis leur ancêtre commun observé. Le commit de la branche par défaut est un commit de consolidation de la release mobile du 18 décembre. `main` contient des correctifs ultérieurs, notamment sur les actions de visite pour les logements loués.

La release historique `7a503550605c055e1e153898cbc353e95eb5dc73` est très divergente de `main` (324 commits en avance et 636 en retard selon la comparaison fournie). Ne pas fusionner ni choisir automatiquement cette release.

**Décision provisoire :** `main` est la référence d'observation de l'audit, car elle contient le commit le plus récent consulté. Le commit unique de la branche par défaut et les différences de l'historique release doivent être documentés avant toute consolidation fonctionnelle.

Aucun statut CI n'est retourné pour le SHA de `main` consulté. Cela ne prouve ni succès ni échec des tests.

## Cartographie initiale

Le projet utilise notamment :
- `lib/features/admin/data` : modèles, repositories et sources API ;
- `lib/features/admin/domain` : entités et contrats repositories ;
- `lib/features/admin/presentation` : écrans, providers et widgets ;
- `lib/features/visits` : domaine visites ;
- `lib/features/support` : assistance utilisateur ;
- `lib/routes` : génération de routes et gardes par rôle.

## Limites

La lecture GitHub ne permet pas de vérifier le working tree local, les modifications non poussées, la configuration locale, l'exécution Flutter, les tests sur appareil ni le fonctionnement réel contre une API de test. Ces contrôles restent requis.

## Historique de sécurité du travail

- Aucun merge effectué.
- Aucun fichier applicatif modifié.
- Branche d'audit indépendante créée.
