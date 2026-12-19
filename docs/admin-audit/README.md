# Audit administratif LogeFacile — Flutter

**État : Phase 0 en cours, non acceptée.** Référence de lecture : `main` SHA `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`. Branche documentaire : `audit/admin-phase-0`.

## Documents
- `00-scope-and-baseline.md` — périmètre, références et divergences Git.
- `06-flutter-screens-navigation.md` — écrans et navigation.
- `07-flutter-data-architecture.md` — sources, modèles, repositories, entités et providers.
- `08-api-flutter-contracts.md` — correspondances API–Flutter observées.
- `09-feature-decision-inventory.md` — décisions fonctionnelles provisoires.
- `10-dependencies-and-risks.md` — dépendances, héritage SHOPPRO et risques.
- `10-tests-and-validation.md` — tests identifiés et résultat CI.
- `11-ci-status-review.md` — historique CI par SHA.
- `11-phase-0-acceptance-report.md` — verdict et conditions de levée.
- `12-admin-access-phase-3-review.md` — revue de la branche de gestion des accès Phase 3.
- `13-admin-navigation-phase-2-review.md` — revue de la branche de navigation Phase 2.

## Validation
- Main + audit documentaire : Flutter analyze échoue sur deux imports inutilisés ; tests ignorés.
- Phase 2 Mobile : plusieurs workflows échouent ; 224 tests passent et 2 échouent (navigation et overflow).
- Phase 3 Mobile : Flutter analyze échoue sur les mêmes warnings ; tests ignorés.

## Limites et décision
La baseline n'est pas consolidée et les tests Mobile sont rouges. Aucune fusion dans `main` pendant la Phase 0.
