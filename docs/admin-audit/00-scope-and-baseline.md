# Phase 0 — Baseline et périmètre de l'audit Flutter

**État :** audit documentaire approfondi en cours — non accepté.  
**Règle :** aucune modification du code applicatif, aucun merge dans main pendant la Phase 0.

## Références vérifiées

- Dépôt : https://github.com/baraka-cmd/LogeFacile_Mobile
- Branche par défaut : `logefacile-phase-1` — `47d8cf366fcc25e82b891e8393eb53afe9e42fbc`.
- `main` : `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.
- Release historique : `release/logefacile-mobile-complete-2026-12-18` — `7a503550605c055e1e153898cbc353e95eb5dc73`.
- Branche d'audit : `audit/admin-phase-0`, créée depuis le SHA main ci-dessus.

## Comparaisons Git complémentaires

| Branche comparée à main | Avance | Retard | Diff observé / décision |
|---|---:|---:|---|
| `logefacile-phase-1` | 1 | 7 | Divergente ; commit de phase et 7 commits main à réconcilier |
| `release/logefacile-mobile-complete-2026-12-18` | 324 | 636 | Très divergente ; ne pas fusionner aveuglément |
| `integration/logefacile-mobile-release-2026-12-17` | 0 | 7 | En retard de 7 commits |
| `integration/logefacile-mobile-final-2026-12-17` | 324 | 636 | Très divergente |
| `feat/admin-navigation-phase-2` | 13 | 7 | Navigation admin centralisée et garde de routes ; candidat de travail, pas baseline |
| `feature/admin-access-phase-3` | 9 | 7 | Changements navigation/admin ; candidat de travail, pas baseline |
| `docs/admin-functional-organization-2026-12-19` | 2 | 7 | Documentation seulement ; PR #30 ouverte |

La branche `feat/admin-navigation-phase-2` ajoute une configuration de navigation et un résolveur de permissions centralisés, et remplace le contrôle dashboard permissif par une permission précise `admin.reports.view`. Elle ajoute aussi la destination `adminListings` et les permissions de lecture bannières/annonces. Ces changements ne sont pas dans le SHA main audité ici.

## Protection Git

Les objets branches Mobile consultés indiquent `protected:false` pour les branches visibles, y compris main. La lecture détaillée de l'endpoint de protection a retourné 403 ; les règles fines ne peuvent donc pas être inspectées. L'état local, working tree et commits non poussés ne sont pas accessibles depuis cette lecture distante.

## Limites de la baseline

La branche main sert de référence de lecture, pas de baseline consolidée définitive. La très forte divergence de la release et les changements Phase 2/3 imposent une revue de contenu et de tests avant sélection.

Aucun merge et aucune modification Flutter applicative n'ont été effectués dans la branche d'audit.
