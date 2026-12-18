# Navigation LogeFacile

Ce document décrit uniquement les routes fonctionnelles de LogeFacile.

## Routes actives

| Domaine | Routes |
|---|---|
| Authentification | `/`, `/onboarding`, `/login`, `/register`, `/register/tenant`, `/register/owner`, `/forgot-password` |
| Découverte | `/home`, `/explore`, `/search`, `/listings`, `/listings/detail` |
| Propriétaires | `/proprietaires`, `/proprietaires/detail` |
| Locataire | `/listings/favorites`, `/visits`, `/visits/detail` |
| Espace propriétaire | `/owner/dashboard`, `/owner/listings`, `/owner/listings/form`, `/owner/visits`, `/owner/reviews` |
| Avis | `/listings/reviews`, `/owner/reviews/detail` |
| Administration | `/admin/dashboard`, `/admin/users`, `/admin/users/detail`, `/admin/access`, `/admin/settings`, `/admin/notifications`, `/admin/notifications/campaigns`, `/admin/audit`, `/admin/legal`, `/admin/faq`, `/admin/banners`, `/admin/listings/detail` |
| Profil et préférences | `/profile`, `/profile/edit`, `/profile/change-password`, `/profile/preferences` |
| Support et légal | `/support`, `/faq`, `/contact-us`, `/support/my-tickets`, `/support/ticket-detail`, `/terms-conditions`, `/privacy-policy`, `/about` |

## Contrôle d'accès

- Les routes locataire sont protégées par le contrôle de rôle locataire/client.
- Les routes propriétaire exigent le rôle propriétaire.
- Les routes administratives appliquent le contrôle des permissions.
- Les comptes hérités vendeur/livreur sont dirigés vers un écran de conversion ; ils ne peuvent pas ouvrir les anciens espaces commerciaux.

## Routes historiques désactivées

Les constantes suivantes sont conservées temporairement dans `lib/routes/app_routes.dart` pour éviter de casser les anciens fichiers archivés. Elles ne sont pas des fonctionnalités disponibles :

- Panier, checkout, commandes et paiements.
- Produits, boutiques, marques et catégories commerciales.
- Adresses de livraison, stocks et promotions.
- Espaces vendeur, livreur et KYC vendeur.
- Rapports de ventes et avis de produits.

`RouteGenerator` intercepte ces noms et affiche un écran indiquant que la fonctionnalité n'est pas disponible dans LogeFacile. Les providers correspondants ne sont plus enregistrés dans `main.dart`.
