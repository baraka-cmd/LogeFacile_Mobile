# Phase 3 — Intégration Flutter de la gestion des accès

## Branche de travail

- Base : `feat/admin-navigation-phase-2`, dont les dernières évolutions de navigation ont été conservées.
- Branche : `feature/admin-access-phase-3-rebased`.

## Écran existant conservé

Le travail adapte `lib/features/admin/presentation/pages/admin_access_screen.dart`. Aucun deuxième écran de gestion des rôles n'est créé.

L'écran utilise le client API existant `AdminMarketplaceApi` pour lire le catalogue attribuable, le rôle `admin_staff`, les rôles personnalisés, le personnel et enregistrer les modifications. Les permissions affichées proviennent de Laravel ; elles ne sont pas codées en dur dans Flutter.

## Changements

- Affichage des métadonnées `sensitivity` et `legacy` retournées par Laravel.
- Mise en évidence des permissions sensibles/critiques et héritées dans l'éditeur de rôle.
- Ajout d'un quatrième onglet « Historique ».
- L'historique réutilise `AdminGovernanceApi.getAuditLogs('logs')` et filtre les actions de création/modification/suppression de rôles et de modification des permissions du personnel.
- L'historique est en lecture seule ; les actions restent exécutées par l'API.
- Le catalogue de navigation Phase 2 est conservé. L'accès à l'écran de gestion reste réservé à l'administrateur principal.

## Limites de validation

- `flutter analyze`, `flutter test`, compilation Android et vérification sur appareil n'ont pas encore été exécutés.
- Les erreurs API de l'onglet historique sont isolées de la lecture des rôles et permissions.
- La visibilité des menus Flutter reste une aide UX ; les middlewares Laravel restent l'autorité de sécurité.
