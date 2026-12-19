# Architecture de navigation administrative LogeFacile

- Statut : implémentation Phase 2 en cours de validation
- Branche : `feat/admin-navigation-phase-2`
- Dépôts associés : `baraka-cmd/LogeFacile_Mobile`, `baraka-cmd/LogeFacile_Api`

## 1. Source centrale

Le catalogue des destinations est défini dans :

- `lib/features/admin/navigation/admin_navigation_config.dart`
- `lib/features/admin/navigation/admin_navigation_resolver.dart`

`AdminNavigationConfig` décrit les identifiants, libellés, routes, icônes, groupes, permissions minimales et destinations principales. Il ne contient aucune requête HTTP et ne prend aucune décision métier.

`AdminNavigationResolver` filtre les destinations à partir de l'utilisateur authentifié et des permissions reçues de Laravel. Une session absente, un compte inactif ou un rôle non administratif produit une liste vide (refus par défaut).

## 2. Composants consommateurs

- `AdminDrawer` : navigation mobile complète, recherche incluse.
- `AdminSidebar` : navigation latérale de tablette et ordinateur.
- `AdminBottomNavBar` : destinations principales autorisées et entrée « Plus » seulement lorsqu'il reste d'autres destinations.
- `AdminScaffold` : choisit la présentation à partir de la largeur disponible et coordonne le contenu.

Aucun de ces composants ne maintient un second catalogue de destinations.

## 3. Présentation responsive

- Moins de 600 px : Drawer et barre inférieure.
- De 600 à 1023 px : Sidebar compacte.
- À partir de 1024 px : Sidebar développée.

Les seuils sont centralisés dans `AdminScaffold` et doivent être vérifiés sur appareils réels et fenêtres redimensionnées.

## 4. Destinations actuellement intégrées

| Groupe | Destination | Permission minimale |
|---|---|---|
| Pilotage | Vue générale | `admin.dashboard.view` ou `admin.reports.view` |
| Pilotage | Utilisateurs | `admin.users.view` |
| Pilotage | Annonces | `admin.listings.view` |
| Assistance et communication | Notifications | `admin.notifications.view` ou `admin.notifications.manage` |
| Assistance et communication | Campagnes | `admin.notifications.campaigns.view`, `admin.notifications.campaigns.manage` ou `admin.notifications.manage` |
| Contenu de la plateforme | Questions fréquentes | `admin.content.view` ou `admin.faq.manage` |
| Contenu de la plateforme | Bannières | `admin.banners.view` |
| Contenu de la plateforme | Documents légaux | `admin.content.view` ou une permission parmi manage/approve/publish |
| Administration et sécurité | Personnel et accès | administrateur principal uniquement |
| Administration et sécurité | Journaux d'audit | `admin.audit.view` |
| Administration et sécurité | Paramètres | `admin.settings.view` |

La vue Utilisateurs et la vue Annonces réutilisent les onglets existants de `LogeFacileAdminDashboardScreen`. Les données sont chargées séparément selon les capacités accordées ; un 403 sur un endpoint non autorisé ne bloque plus les autres onglets.

## 5. Fonctionnalités volontairement non exposées

Aucune destination administrative active n'est créée pour les modules dont l'écran ou l'API d'administration n'est pas encore disponible :

- gestion administrative des visites ;
- boîte de réception du support et messages de support ;
- profils propriétaires et workflow de vérification immobilière ;
- administration générale de tous les avis et signalements ;
- rapports immobiliers spécialisés.

Les écrans commerciaux hérités restent conservés pour compatibilité technique, mais ne font pas partie du catalogue LogeFacile.

## 6. Routes directes

`RouteGenerator` applique `RoleRouteGuard.adminGate` à toutes les routes `/admin/*` actives. Le résolveur contrôle aussi les routes directes. La création d'utilisateur exige `admin.users.create`, distinct de `admin.users.view`.

Les vues en lecture seule restent accessibles avec les capacités de consultation ; les commandes de création, modification, publication, diffusion et archivage sont masquées selon leurs permissions dédiées. La navigation Flutter ne remplace jamais le middleware Laravel `admin.panel`.
