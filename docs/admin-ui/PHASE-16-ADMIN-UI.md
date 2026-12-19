# Phase 16 — Refonte visuelle et expérience utilisateur du backoffice LogeFacile

## Périmètre

Cette phase porte uniquement sur la présentation Flutter de l'administration. Elle ne modifie aucun endpoint, modèle métier, règle métier, permission serveur, calcul, statut, workflow, ni contrat API.

## Identité visuelle

Le backoffice réutilise le système global LogeFacile existant :
- blanc ;
- accent jaune-orangé `#F4B740` ;
- noir profond `#171717` ;
- rouge `#D92D20`, réservé aux erreurs et actions destructives ;
- nuances neutres et variantes tonales déjà définies dans `AppColorValues`, `AppColors` et `AppTheme` ;
- typographie Poppins et composants Material 3 du thème partagé.

Aucune palette parallèle n'est créée.

## Structure responsive

Le shell administratif commun applique les seuils suivants :
- **Mobile :** largeur inférieure à 600 dp, en-tête compact, Drawer et navigation inférieure limitée à cinq destinations.
- **Tablette :** de 600 à 1023 dp, rail latéral compact persistant.
- **Desktop :** à partir de 1024 dp, sidebar persistante complète, en-tête partagé et contenu centré avec largeur maximale.

La navigation latérale et inférieure filtre les destinations à partir des permissions présentes dans le profil authentifié. Les contrôles d'accès serveur et les guards de routes restent l'autorité.

## Composants harmonisés

- `AdminScaffold` : shell responsive partagé.
- `AdminAppBar`, `AdminSidebar`, `AdminDrawer`, `AdminBottomNavBar` : navigation et identité LogeFacile.
- `AdminHeader` : composant historique aligné sur le thème et adaptable aux petits écrans.
- `AdminStatCard`, `AdminDataTable`, `AdminFilterBar`, `AdminPagination` : composants de données réutilisables. Sur téléphone, les lignes du tableau deviennent des cartes verticales et les filtres se répartissent sur plusieurs lignes ; sur tablette et ordinateur, les tableaux conservent leur présentation en colonnes.
- `AdminLoadingState` : squelettes statistiques adaptés à la largeur disponible.
- `LogeFacileAdminDashboardScreen` : intégration au shell partagé sans modifier son chargement, ses permissions, ses onglets ou ses données.

## Validation automatisée

Le workflow `admin-ui-phase16-quality` analyse les composants touchés, exécute les tests de navigation responsive et lance la suite Flutter complète.

Les tests responsive couvrent les largeurs mobile, tablette et desktop, la présence des navigations attendues, l'ouverture du Drawer, l'absence de branding SHOPPRO dans le parcours administratif couvert, ainsi que le rendu des tableaux et filtres sur un viewport mobile de 320 dp.

## Hors périmètre

Aucune fusion des phases 12 à 15, aucune modification du dépôt API, aucune modification des règles métier ou des autorisations backend. Cette branche est destinée à une revue Phase 16 séparée.
