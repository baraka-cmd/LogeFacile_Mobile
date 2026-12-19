# Dépendances croisées et risques — audit Flutter

**Référence :** `main` — `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.

## 1. Matrice de dépendances

| Domaine | Flutter | API | État |
|---|---|---|---|
| Dashboard | page, provider, repository, source | AdminDashboardController/Service/Resource | présent, permission dashboard incohérente côté staff |
| Utilisateurs | liste, détail, création, provider et source | AdminUserController | présent, pagination et permissions à valider |
| Annonces | détail existant, source LogeFacile list/detail/moderate | AdminListingController | endpoint liste présent ; page liste admin non identifiée |
| Visites | feature métier locataire/propriétaire | VisitController/VisitService | pas de client ni écran admin dédié |
| Avis immobiliers | écrans d'avis et détail | ListingReviewController + signalements admin | distinguer avis immobiliers et anciens avis produit |
| Support | feature tickets utilisateur | SupportTicketController/TicketMessageController | pas d'inbox administrative identifiée |
| KYC | écran admin KYC | AdminKycController / SellerKycService | modèle vendeur historique |
| Notifications | écrans, sources, providers | AdminNotificationController/CampaignController | contrats à relier route par route |
| Accès/audit | écrans accès et audit | AdminAccessController/AdminAuditController | permissions et restrictions super-admin à valider |
| Commerce | nombreuses pages et providers SHOPPRO | routes conditionnelles legacy | routes Flutter désactivées pour plusieurs pages |

## 2. Héritage commercial visible

Le `AdminDrawer` contient encore les sections et destinations :
- rapports des ventes et marketplace ;
- produits, catégories, marques et stocks ;
- vendeurs/boutiques et KYC ;
- commandes et promotions.

Le `RouteGenerator` déclare un ensemble `_disabledLegacyRoutes` contenant notamment les routes administratives de statistiques commerciales, produits, catégories, marques, commandes, vendeurs, KYC, stocks, promotions et anciens avis. Il existe donc un risque de menu affichant des destinations qui sont volontairement bloquées par le générateur de routes. Il faut vérifier le filtre effectif du drawer, les rôles et les conditions de navigation avant toute suppression.

## 3. Risques de contrat

- `LogeFacileAdminApi` fixe actuellement `per_page=50` et le repository n'expose pas la pagination Laravel.
- `loadAll()` combine plusieurs requêtes ; une panne partielle peut affecter le chargement global.
- Le dashboard staff peut être visible avec une permission `admin.*` quelconque alors que Laravel demande `admin.reports.view`.
- La modération Flutter transmet `moderation_status` et `reason`; Laravel exige un motif si le statut devient `removed`.
- Les erreurs serveur doivent être présentées sans exposer les détails sensibles.
- Le filtrage d'un écran par permissions ne protège pas les données si l'API est mal autorisée.

## 4. Dépendances à protéger

- AuthProvider et TokenService pour la session et les appels HTTP.
- Entités et repositories communs aux rôles locataire/propriétaire.
- Notifications et préférences partagées avec visites et avis.
- Annonces, images, profils propriétaires, avis et visites.
- Les fonctions SHOPPRO encore utilisées par des profils ou routes legacy.

Aucune dépendance ne doit être supprimée sans recherche de références, vérification de la configuration et tests de non-régression.

## 5. Branches concurrentes de navigation/admin

Les branches `feat/admin-navigation-phase-2` et `feature/admin-access-phase-3` existent et divergent de `main`. Elles contiennent des changements Flutter substantiels (nouveaux fichiers de configuration/résolution de navigation, garde de routes et modifications du drawer). Elles ne doivent pas être ignorées dans la sélection de baseline ou fusionnées automatiquement.

## 6. Limites

Lecture distante uniquement. Aucun test Flutter, analyse statique, build Android/iOS ou essai sur appareil n'a été exécuté pendant cette revue.
