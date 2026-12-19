# Correspondance navigation et permissions Laravel

- Statut : implémentation Phase 2 en cours de validation
- Branche : `feat/admin-navigation-phase-2`

## 1. Source des capacités

L'API d'authentification utilise `App\\Http\\Resources\\Api\\Auth\\UserResource`. Lorsque les rôles sont chargés, cette ressource retourne les rôles actifs et l'union des permissions actives.

Flutter lit ces informations dans `UserModel.fromJson` et les conserve dans l'entité `User`. Le client ne fabrique pas de permission. Le résolveur reconnaît les permissions des rôles administratifs personnalisés uniquement lorsque le compte possède également le rôle système `admin_staff`. Une permission `admin.*` attribuée à un propriétaire ou locataire sans ce rôle ne suffit pas.

## 2. Correspondance des destinations

| Route Flutter | Permission Laravel |
|---|---|
| `/admin/dashboard` | `admin.dashboard.view` ou `admin.reports.view` |
| `/admin/users` | `admin.users.view` |
| `/admin/listings` | `admin.listings.view` |
| `/admin/listings/detail` | `admin.listings.view` |
| `/admin/notifications` | `admin.notifications.view` ou `admin.notifications.manage` |
| `/admin/notifications/campaigns` | `admin.notifications.campaigns.view`, `admin.notifications.campaigns.manage` ou `admin.notifications.manage` |
| `/admin/faq` | `admin.content.view` ou `admin.faq.manage` |
| `/admin/banners` | `admin.banners.view` |
| `/admin/legal` | `admin.content.view`, `admin.legal.manage`, `admin.legal.approve` ou `admin.legal.publish` |
| `/admin/audit` | `admin.audit.view` |
| `/admin/settings` | `admin.settings.view` |
| `/admin/access` | administrateur principal uniquement |

Les routes historiques `/admin/users/detail` et `/admin/users/create` restent désactivées par `RouteGenerator` dans cette phase ; elles ne sont pas des destinations actives.

## 3. Permissions d'action

L'accès à une page ne confère pas automatiquement les droits d'action.

- Consultation des utilisateurs : `admin.users.view`.
- Suspension : `admin.users.suspend`.
- Réactivation / mise à jour : `admin.users.update`.
- Création : `admin.users.create`.
- Consultation des annonces : `admin.listings.view`.
- Modération des annonces : `admin.listings.manage`.
- Lecture des bannières : `admin.banners.view`.
- Gestion des bannières : `admin.banners.manage`.
- Consultation des FAQ : `admin.content.view` ou `admin.faq.manage`.
- Création, modification, archivage des FAQ et catégories : `admin.faq.manage`.
- Publication / dépublication des FAQ et catégories : `admin.faq.publish`.
- Publication des FAQ : `admin.faq.publish`.
- Consultation des documents légaux : `admin.content.view` ou une permission légale dédiée.
- Création, modification et archivage des documents légaux : `admin.legal.manage`.
- Approbation : `admin.legal.approve` ; publication / dépublication : `admin.legal.publish`.
- Consultation des notifications : `admin.notifications.view` ou `admin.notifications.manage` ; leur mutation exige `admin.notifications.manage`.
- Consultation des campagnes : `admin.notifications.campaigns.view`, `admin.notifications.campaigns.manage` ou `admin.notifications.manage` ; création / annulation exige une permission de gestion, diffusion / programmation exige `admin.notifications.campaigns.manage` ou `admin.notifications.broadcast`.

Les actions utilisateur et de modération sont masquées dans les onglets LogeFacile lorsqu'elles ne sont pas accordées. Laravel reste responsable du contrôle final.

## 4. Alignement du catalogue attribuable

`AdminAccessController::MANAGEABLE_PERMISSIONS` a été complété pour inclure les permissions déjà présentes dans le registre et nécessaires aux destinations LogeFacile :

- `admin.listings.view`
- `admin.listings.manage`
- `admin.banners.view`
- `admin.banners.manage`
- `admin.legal.approve`

Les identifiants de permissions proposés dans les documents d'architecture ne sont pas créés automatiquement s'ils ne correspondent pas à un workflow existant.

## 5. Autorité serveur

Les routes API administratives restent protégées par :

- `auth:sanctum`
- `user.active`
- `admin.panel`

`CheckAdminPanelAccess` réévalue les permissions sur chaque requête et journalise les refus. Les routes de documents KYC sensibles et de gouvernance du personnel ne sont pas rendues accessibles par une simple permission de consultation générale.

Le catalogue Flutter est un filtre d'interface, jamais une frontière de sécurité. Un membre du personnel (`admin_staff`) sans permission de destination n'obtient aucun lien ; un rôle personnalisé affecté à ce membre avec une permission correspondante peut voir la destination. Un compte sans rôle `admin_staff` reste refusé même s'il porte isolément une permission `admin.*`. Laravel applique le même contrôle.
