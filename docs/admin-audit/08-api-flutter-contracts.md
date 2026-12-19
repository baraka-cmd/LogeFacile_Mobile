# Matrice initiale des contrats API ↔ Flutter administrateur

**Références :** API `main` SHA `93b0620c7be8f155ef4ddc69a9df0abeadf89f45`, Mobile `main` SHA `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.

## Client administratif LogeFacile

`LogeFacileAdminApi` expose actuellement :
- `GET /admin/dashboard`
- `GET /admin/users?per_page=50&search=&status=`
- `GET /admin/annonces?per_page=50&search=&moderation_status=`
- `GET /admin/annonces/{id}`
- `POST /admin/users/{id}/activate`
- `POST /admin/users/{id}/deactivate`
- `PATCH /admin/annonces/{id}/moderation`

Le client utilise `http`, le token via `TokenService`, et décode les réponses JSON.

## Correspondances observées

| Opération | Flutter | Laravel | État de lecture |
|---|---|---|---|
| Dashboard | `dashboard()` | `GET /v1/admin/dashboard` | Correspondance de chemin et modèle identifiée |
| Liste utilisateurs | `users()` | `GET /v1/admin/users` | Correspondance de chemin et paramètres identifiée |
| Liste annonces | `listings()` | `GET /v1/admin/annonces` | Correspondance de chemin et filtres identifiés |
| Détail annonce | `listingDetail()` | `GET /v1/admin/annonces/{listing}` | Correspondance identifiée |
| Activer/désactiver | `activateUser()`, `deactivateUser()` | Routes POST correspondantes | Correspondance identifiée |
| Modérer | `moderateListing()` | PATCH + `ModerateListingRequest` | Noms de champs concordants |

Le modèle Flutter du dashboard attend `data.statistics`, structure fournie par `AdminDashboardResource`.

## Points à vérifier

- Le repository transforme `data` en listes mais n'exploite pas l'objet `pagination` renvoyé par Laravel ; le client fixe `per_page=50`.
- Le provider `loadAll()` lance dashboard, utilisateurs et annonces ensemble ; les erreurs partielles et le rafraîchissement de sections indépendantes doivent être vérifiés.
- `moderateListing()` transmet `moderation_status` et `reason`. Laravel exige un motif si le statut est `removed`.
- Le contrôle Flutter par rôle/permission ne remplace jamais le contrôle Laravel.
- Les autres sources API administratives (utilisateurs, KYC, avis, notifications, paramètres, catalogue hérité) restent à relier individuellement aux routes et contrats exacts.

## Fonctionnalités absentes de la matrice actuelle

Aucun client d'administration de visites ni de tickets n'a été identifié dans `LogeFacileAdminApi`. Les clients de visites et de support existants servent les parcours utilisateur ; ils ne prouvent pas l'existence d'une supervision administrative.
