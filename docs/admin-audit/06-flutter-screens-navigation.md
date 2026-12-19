# Inventaire initial Flutter — navigation et écrans administratifs

**Référence :** branche `main`, SHA `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.  
**État :** lecture du code, non validé sur appareil.

## Architecture retrouvée

L'espace administratif est organisé sous `lib/features/admin` avec :
- `data/models`, `data/repositories`, `data/sources` ;
- `domain/entities`, `domain/repositories` ;
- `presentation/pages`, `presentation/providers`, `presentation/widgets`.

Composants de navigation retrouvés : `admin_scaffold.dart`, `admin_drawer.dart`, `admin_sidebar.dart`, `admin_bottom_nav_bar.dart`, `admin_confirm_dialog.dart`, recherche, filtres, pagination et états de chargement/erreur/vide.

## Écrans retrouvés

Dashboard LogeFacile, utilisateurs, détail utilisateur, détail annonce, avis, détail avis, accès, audit, notifications, campagnes, paramètres, documents légaux, FAQ, bannières, KYC, ainsi que plusieurs écrans de commerce hérités (produits, commandes, stocks, promotions, vendeurs, marques, catégories, rapports de ventes).

## Navigation commerciale résiduelle

Le menu `AdminDrawer` contient encore des entrées telles que :
- Rapport des ventes et rapports marketplace ;
- Produits, catégories, marques et stocks ;
- Vendeurs et boutiques ;
- Commandes et promotions.

Ces éléments doivent être classés selon leurs dépendances et leurs usages avant toute désactivation.

## Lacunes à confirmer

- Aucun écran de liste/supervision administrative des visites n'a été identifié dans l'arborescence admin consultée.
- Aucun écran d'inbox administrative des tickets n'a été identifié dans l'arborescence admin consultée.
- Un écran `admin_listing_detail_screen.dart` existe, mais un écran de liste administrative dédié aux annonces n'a pas été identifié dans les pages consultées.
- Les liens entre routes nommées, permissions, écrans et callbacks de déconnexion doivent être inspectés intégralement.

## Permissions Flutter

Dans `AdminDrawer::_visibleSections`, les utilisateurs administrateurs voient les sections complètes. Pour le personnel, un mapping de permissions est utilisé pour filtrer les liens. Il faut comparer ce mapping à la table des permissions Laravel et aux contrôles backend. Ce filtrage UI n'est pas une protection serveur.
