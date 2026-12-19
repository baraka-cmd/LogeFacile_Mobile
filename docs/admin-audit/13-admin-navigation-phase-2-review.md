# Revue de la branche Mobile — feat/admin-navigation-phase-2

**Branche :** `feat/admin-navigation-phase-2`, SHA `a212e557532be8594c416034ca5081c6f63299f4`.  
**PR existante :** #32, brouillon vers `logefacile-phase-1`.  
**Verdict : BLOQUÉE — plusieurs workflows et tests échouent.

## Contenu

- Catalogue de navigation centralisé dans `admin_navigation_config.dart`.
- Résolveur de permissions partagé par Drawer, Sidebar, barre inférieure et garde de routes.
- Scaffold responsive téléphone/tablette/ordinateur.
- Destination annonces et correspondance des permissions.
- Tests dédiés de navigation, routes et permissions.
- Les destinations visites et inbox support ne sont pas exposées tant que les endpoints admin correspondants n'existent pas.

## Résultats CI sur le SHA Phase 2

Les workflows consultés montrent plusieurs échecs :
- `Flutter quality checks` : échec à l'analyse, 37 problèmes dont deux warnings d'imports inutilisés dans `home_appbar.dart`.
- `LogeFacile mobile regression tests` : échec du test `mobile navigation uses LogeFacile destinations and search`, qui ne trouve pas le texte `Journaux d’audit`.
- `Flutter owner listings quality` : 224 tests réussis, 2 échoués.
- `Flutter review quality` : 224 tests réussis, 2 échoués.
- `LogeFacile design system quality` : analyse signalant 717 problèmes et tests échouant.
- `LogeFacile Mobile complete integration` : régression complète échouée, 224 tests réussis et 2 échoués.

Deux échecs de tests communs :
1. `admin_navigation_test.dart` : le finder ne trouve pas le libellé `Journaux d’audit`.
2. `admin_users_screen_test.dart` : overflow RenderFlex de 106 pixels en bas de l'écran compact.

Runs :
- https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478778219
- https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478778163
- https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478778158
- https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478778167
- https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478778155
- https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478885393

## Divergence et risques

La PR #32 cible `logefacile-phase-1`, mais sa base initiale était `47d8cf...`. La branche par défaut Mobile est désormais `3239ac...`. La comparaison actuelle indique que Phase 2 est 73 commits en avance et 3 en retard par rapport à la branche par défaut courante. Elle doit être réconciliée avant intégration.

La PR est mergeable au sens GitHub, mais la suite de tests est rouge. La présence de tests de navigation n'est pas suffisante : les scénarios d'interface mobile montrent encore un libellé non trouvé et un débordement d'écran.

**Décision : conserver la PR en brouillon ; corriger les deux tests et les warnings, actualiser la base, puis relancer tous les workflows avant tout merge.**
