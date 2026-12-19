# Revue de la branche Mobile — feature/admin-access-phase-3

**Branche examinée :** `feature/admin-access-phase-3`, SHA `89d171afd59c5532655c4bbd99ef0c43c765e296`.  
**CI :** aucune exécution GitHub Actions retrouvée pour cette branche au moment du contrôle.  
**Décision :** candidate non validée, non fusionnée.

## 1. Changements identifiés

- Modification importante de `lib/features/admin/presentation/pages/admin_access_screen.dart` (1540 lignes).
- L'écran gère catalogue de permissions, affectation au rôle `admin_staff`, rôles personnalisés, attribution des rôles au personnel et historique.
- L'écran appelle les sources `AdminMarketplaceApi` et `AdminGovernanceApi`.
- La branche contient également la configuration de navigation et le résolveur de permissions administratives.

## 2. Correspondance API

Les appels de gestion des permissions dans `AdminMarketplaceApi` ciblent les routes Laravel :
- `GET /admin/access/permissions`
- `GET /admin/access/staff-role`
- `PUT /admin/access/staff-role/permissions`
- `GET /admin/access/roles`
- `POST /admin/access/roles`
- `PUT /admin/access/roles/{id}`
- `DELETE /admin/access/roles/{id}`
- `GET /admin/access/staff`
- `PUT /admin/access/staff/{userId}/roles`

Ces routes correspondent au groupe `AdminAccessController` examiné sur la branche API Phase 3.

## 3. Écarts d'architecture et de technologie

### Appel Dio depuis l'écran d'accès

`AdminAccessScreen` instancie directement `AdminMarketplaceApi`, qui utilise Dio pour les opérations de permissions et rôles. Cela ne respecte pas la contrainte technique définie pour LogeFacile Mobile : utiliser `package:http` pour les appels API plutôt que réintroduire Dio hérité de SHOPPRO. Le point doit être corrigé ou explicitement réévalué avant intégration.

### Couplage écran / sources

L'écran instancie directement deux sources API et orchestre les appels depuis la page. Il contourne le découpage data/domain/presentation déjà présent dans le projet (repository et provider). Cela complique les tests, la gestion des erreurs, la réutilisation et l'isolation des responsabilités.

### Taille et testabilité

Le fichier `admin_access_screen.dart` atteint 1540 lignes et concentre plusieurs domaines : permissions, rôles personnalisés, attribution staff, historique et dialogues. Il doit être décomposé en widgets/services/providers testables, sans modifier le comportement attendu.

### Sensibilité des permissions

L'interface affiche les niveaux `critical` et `high`, mais la liste reçue du backend peut inclure des droits critiques déclarés assignables. L'interface ne doit pas être considérée comme une barrière de sécurité : le backend doit appliquer la décision d'assignabilité.

## 4. Tests absents / validation

Aucun fichier de test Flutter ciblant `AdminAccessScreen`, `AdminMarketplaceApi` pour les opérations de gouvernance, ou la matrice de permissions Phase 3 n'a été trouvé dans l'arbre de cette branche.

Aucune exécution GitHub Actions n'a été retrouvée pour `89d171afd59c5532655c4bbd99ef0c43c765e296`. Il reste à exécuter :
- formatage Dart ;
- analyse Flutter ;
- tests unitaires source/API ;
- tests widget de permissions, rôles, chargement, erreurs, sauvegarde et confirmations ;
- tests de navigation admin/admin_staff ;
- tests d'intégration contre l'API Phase 3.

## 5. Divergence Git

La branche Mobile Phase 3 est divergente de `feat/admin-navigation-phase-2` (4 commits en avance, 33 en retard selon la comparaison GitHub). Elle ne doit pas être fusionnée comme remplacement de Phase 2. Il faut choisir une baseline commune et reporter proprement les changements de l'écran d'accès dans l'architecture de navigation retenue.

**Décision : ne pas merger avant réconciliation, migration vers http/repository/provider et validation Flutter complète.**
