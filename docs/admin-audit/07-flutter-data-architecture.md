# Cartographie de l'architecture de données Flutter — administration

**Référence observée :** `main` — `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.  
**Méthode :** lecture de l'arborescence et des sources administratives. Aucun build ni test local n'a été exécuté.

## 1. Architecture existante

Le projet utilise une séparation par feature avec les couches suivantes :

- `data/sources` : clients HTTP et sérialisation des réponses ;
- `data/models` : modèles JSON ;
- `data/repositories` : implémentations des contrats de dépôt ;
- `domain/entities` : entités métier ;
- `domain/repositories` : contrats abstraits ;
- `presentation/providers` : état et orchestration ;
- `presentation/pages` et `widgets` : écrans et composants.

Il s'agit d'une architecture déjà organisée ; l'audit ne recommande pas de déplacer arbitrairement tous les fichiers.

## 2. Feature LogeFacile administrative

Fichiers principaux identifiés :

| Couche | Fichiers |
|---|---|
| Source API | `data/sources/logefacile_admin_api.dart` |
| Repository | `data/repositories/logefacile_admin_repository_impl.dart` |
| Contrat repository | `domain/repositories/logefacile_admin_repository.dart` |
| Entités | `domain/entities/logefacile_admin.dart` |
| Provider | `presentation/providers/logefacile_admin_provider.dart` |
| Dashboard | `presentation/pages/logefacile_admin_dashboard_screen.dart` |
| Dashboard stats | `data/models/dashboard_stats_model.dart`, `domain/entities/dashboard_stats.dart` |
| Utilisateurs | `data/models/admin_user_model.dart`, entités et écrans dédiés |
| Annonces | entité `AdminListingSummary`, détail annonce, opérations de modération |

Le client `LogeFacileAdminApi` utilise `package:http`, construit les URI à partir de `ApiConstants.baseUrl`, ajoute les en-têtes d'authentification et traite les réponses non-2xx. Il expose actuellement le dashboard, les utilisateurs, les annonces, le détail d'annonce, activation/désactivation et modération.

## 3. État et orchestration

`LogeFacileAdminProvider` conserve le dashboard, les utilisateurs et les annonces. `loadAll()` déclenche ces chargements ensemble ; des méthodes dédiées chargent séparément les utilisateurs, les annonces, un détail, une bascule de statut et une modération.

Points à vérifier :
- résultat partiel si une des trois requêtes initiales échoue ;
- conservation des données précédentes pendant un rafraîchissement ;
- annulation ou protection contre les réponses réseau tardives ;
- pagination serveur : le repository actuel transforme `data` en listes et n'expose pas l'objet `pagination` ;
- rafraîchissement des compteurs après action ;
- traitement uniforme des erreurs 401/403/404/422/409.

## 4. Autres sous-features administratives

Des sources, repositories, entités et providers séparés existent pour dashboard, utilisateurs, notifications, campagnes, avis, paramètres, commandes, promotions, stocks, produits, catégories, marques et statistiques. Une partie de ces modules correspond à l'héritage SHOPPRO et ne doit pas être considérée comme un module LogeFacile actif simplement parce que ses fichiers compilent.

## 5. Routage et contrôle d'accès Flutter

- Constantes de routes dans `lib/routes/app_routes.dart`.
- Résolution dans `lib/routes/route_generator.dart`.
- Contrôle de rôle et permissions dans `lib/routes/role_route_guard.dart`.
- Filtrage du menu dans `AdminDrawer`.

Le contrôle Flutter améliore l'expérience et évite d'afficher des destinations non autorisées, mais il n'est jamais une autorisation serveur.

### Écart confirmé : accès au dashboard staff

Dans `RoleRouteGuard._hasRoutePermission()`, la route `adminDashboard` est visible si l'utilisateur possède n'importe quelle permission commençant par `admin.`. Le middleware Laravel associe pourtant `GET /admin/dashboard` à `admin.reports.view`. Un membre du personnel doté uniquement d'une permission notifications ou paramètres peut donc atteindre l'écran, mais recevoir un refus de l'API dashboard. Il faut harmoniser l'UX avec la permission backend exacte ou concevoir une réponse dashboard adaptée aux droits.

### Écrans sans route métier dédiée

Aucun écran admin de visites ni d'inbox support n'a été identifié. Le détail annonce existe, mais l'écran de liste admin des annonces doit être confirmé dans le routage et les pages réelles.

## 6. Dépendances et configuration

`pubspec.yaml` contient `http` et `dio`; le commentaire indique que Dio est conservé pour les anciens modules SHOPPRO désactivés. La dépendance réelle doit être vérifiée par recherche d'import et analyse statique avant retrait.

Les tests existants couvrent certains modèles, sources, providers, widgets et navigation admin. Ils ne remplacent pas les tests d'intégration contre les contrats Laravel.
