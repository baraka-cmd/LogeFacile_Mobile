# Phase 5 — Implémentation Flutter du module utilisateurs

## 1. Écrans existants conservés

Le travail personnalise les écrans existants :
- `admin_users_screen.dart` ;
- `admin_user_detail_screen.dart` ;
- `admin_user_create_screen.dart`.

Aucun deuxième module de gestion des comptes n’est introduit.

## 2. Liste

- Recherche serveur par nom, email, téléphone ou identifiant.
- Délai de saisie de 350 ms avant requête.
- Génération de requête dans le provider : une réponse ancienne ne peut pas remplacer les résultats d’une recherche plus récente.
- Filtres combinables : profil métier, statut (y compris comptes supprimés logiquement) et intervention nécessaire.
- Pagination pilotée par les métadonnées Laravel, y compris `has_more`.
- Les coordonnées sont masquées si le backend ne retourne pas la permission de les consulter.
- Les badges et compteurs distinguent propriétaire et locataire ; les anciennes statistiques de commandes et de dépenses sont retirées de cette fiche.

## 3. Fiche

Le modèle Dart représente le profil métier, les compteurs immobiliers, le statut, les dates et les motifs autorisés par le backend.

La fiche présente :
- identité et informations autorisées ;
- statistiques du propriétaire (annonces publiées/disponibles/louées/retirées, visites et avis signalés) ou du locataire (favoris, visites et avis publiés/signalés) ;
- dernière connexion si connue, sinon « Non disponible » ;
- historique administratif uniquement si le backend le renvoie ;
- listes paginées dépliables : visites, avis, favoris (locataire) et support.

Les listes d’activité ne sont chargées qu’à l’ouverture de leur section. Elles utilisent `GET /admin/users/{id}/activity`, la permission `admin.users.view_activity` et la pagination serveur. Un bouton « Charger plus » récupère la page suivante.

Une restriction du propriétaire retire ses annonces du catalogue public sans les supprimer ni les dépublier ; les visites déjà créées sont conservées et restent consultables dans les sections d’activité. Les actions visibles dépendent des permissions de l’acteur et du type du compte cible. Les comptes administratifs ne peuvent pas être gérés par un autre membre du personnel.

## 4. Création

Le formulaire ne propose que les profils métier « Locataire » et « Propriétaire ». Il ne demande plus de mot de passe permanent et ne propose aucun rôle administratif.

La fiche d’un compte supprimé logiquement reste consultable avec les droits requis ; l’action « Restaurer » le remet en état désactivé. Une activation séparée est nécessaire avant toute reconnexion. Les actions « Supprimer » et « Restaurer » sont protégées par leurs permissions dédiées.

Après création, le message indique si le serveur a confirmé l’envoi du lien sécurisé de définition du mot de passe. Un échec d’envoi n’est pas présenté comme un succès d’invitation.

## 5. Suspension

Le formulaire demande un motif obligatoire et propose une durée ou une suspension sans date de fin. Le bouton reste bloqué pendant l’action et le statut n’est actualisé qu’après la réponse du backend.

## 6. Couche de données et état

- `AdminUserApi` transmet les filtres et les appels d’activité paginés.
- `AdminUserRepository` expose les contrats de liste paginée, d’activité, de création sécurisée et d’actions.
- `AdminUserProvider` gère les générations de recherche, la pagination et le cache des sections d’activité.
- `AdminUserModel` convertit les ressources API vers l’entité `AdminUser`.

Les appels HTTP restent hors des widgets.

## 7. Vérifications Flutter

Tests existants adaptés :
- `test/features/admin/presentation/pages/admin_users_screen_test.dart` : rendu compact de la liste ;
- `test/features/admin/presentation/providers/admin_user_provider_test.dart` : cache, pagination et erreurs des sections d’activité.

Validation CI confirmée : Flutter quality checks, analyse et tests, design system, owner listings, review quality, intégration mobile et régression mobile sont tous terminés avec succès sur le commit validé.
