# Tests Flutter et limites de validation — inventaire initial

**Exécution :** aucune commande Flutter n'a été exécutée dans un environnement de build pendant cet audit distant. Les checks GitHub du commit de référence ne sont pas retournés.

## Tests repérés

- Tests admin : navigation, dashboard, audit, campagnes, écrans de rapports et utilisateurs.
- Tests du domaine visites : modèle, liste, provider et détail.
- Tests avis et support : providers, écrans et modèles.
- Tests de navigation legacy commerce.

## Contrôles à réaliser

- `flutter pub get` dans un environnement contrôlé.
- `flutter analyze`.
- `flutter test` complet.
- Tests widget des états loading/success/error/empty/partial.
- Tests des filtres, pagination, recherche et double soumission.
- Vérification des permissions affichées pour admin et admin_staff.
- Tests API mockés et tests d'intégration contre une API isolée.
- Vérification des parcours sur émulateur/appareil.

Un test widget de navigation ne prouve pas qu'un endpoint réel est autorisé ou que l'opération persiste en base.
