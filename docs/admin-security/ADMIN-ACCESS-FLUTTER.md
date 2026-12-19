# Phase 3 — Intégration Flutter de la gestion des accès

## Branche de travail

- Base : branche courante `feat/admin-navigation-phase-2` ; les dernières évolutions de navigation sont conservées.
- Branche : `feature/admin-access-phase-3-final`.

## Écran existant conservé

Le travail adapte `lib/features/admin/presentation/pages/admin_access_screen.dart`. Aucun deuxième écran de gestion des rôles n'est créé.

L'écran utilise le client API existant `AdminMarketplaceApi` pour lire le catalogue attribuable, le rôle `admin_staff`, les rôles personnalisés, le personnel et enregistrer les modifications. Les permissions affichées proviennent de Laravel ; elles ne sont pas codées en dur dans Flutter.

## Changements

- Affichage des métadonnées `sensitivity` et `legacy` retournées par Laravel.
- Mise en évidence des permissions sensibles/critiques et héritées dans l'éditeur de rôle.
- Confirmation explicite avant l'enregistrement d'une permission sensible ou critique, pour le rôle `admin_staff` et les rôles personnalisés.
- Envoi de `expected_version` lors des modifications de rôles ; les erreurs HTTP `401`, `403`, `409`, `422` et `500` reçoivent des messages adaptés.
- `AuthProvider` actualise le profil et les permissions lorsque l'application revient au premier plan ; `notifyListeners()` met à jour le résolveur de navigation. L'API continue de contrôler chaque opération même si le cache UI est momentanément ancien.
- Affichage des permissions historiques, inactives ou inconnues en lecture seule ; Flutter n'envoie que les permissions actives attribuables et Laravel préserve les autres.
- Ajout d'un quatrième onglet « Historique ».
- L'historique réutilise `AdminGovernanceApi.getAuditLogs('logs')` et filtre les actions de création/modification/suppression de rôles et de modification des permissions du personnel.
- L'historique est en lecture seule ; les actions restent exécutées par l'API.
- Les changements de navigation Phase 2 récents sont préservés.
- Le catalogue de navigation Phase 2 est conservé et utilise les permissions canoniques dashboard/contenu/notifications, avec fallback dashboard historique.
- L'accès aux campagnes utilise uniquement `admin.notifications.view`, `admin.notifications.manage` et `admin.notifications.broadcast`, qui existent dans le catalogue API. Les anciens identifiants `admin.notifications.campaigns.view/manage` ne donnent plus accès au menu s'ils ne sont pas reconnus par le backend.
- `AdminNavigationResolver` exige désormais le rôle actif `admin` ou `admin_staff` ; une permission `admin.*` isolée ne transforme pas un locataire/propriétaire en personnel.
- L'accès à l'écran de gestion reste réservé à l'administrateur principal.

## Limites de validation

- Le workflow GitHub `.github/workflows/flutter-quality.yml` analyse explicitement `admin_access_screen.dart`, `admin_marketplace_api.dart` et `admin_governance_api.dart` avant la suite Flutter.
- `flutter analyze`, `flutter test`, compilation Android et vérification sur appareil restent en attente du résultat des workflows.
- Les erreurs API de l'onglet historique sont isolées de la lecture des rôles et permissions.
- La visibilité des menus Flutter reste une aide UX ; les middlewares Laravel restent l'autorité de sécurité.


## Validation CI

- Analyse ciblée des fichiers d'accès et d'authentification : réussie, sans erreur bloquante.
- Tests ciblés navigation/admin/AuthProvider : 13 réussis.
- Suite Flutter complète : 262 tests réussis.
- Les permissions effectives restent recalculées par Laravel à chaque requête ; le profil Flutter est rafraîchi au retour au premier plan.
