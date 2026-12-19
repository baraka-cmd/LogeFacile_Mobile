# Rapport d'acceptation — Phase 0 Mobile

**Verdict : NON ACCEPTÉE / BLOQUÉE.** Le workflow Flutter de la branche d'audit et celui de la branche Phase 3 échouent à l'analyse ; les tests Flutter sont ignorés.

## 1. Références

- Dépôt : `baraka-cmd/LogeFacile_Mobile`
- Référence de lecture : `main` — `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`
- Branche documentaire : `audit/admin-phase-0`, PR #31.
- Branche Phase 3 candidate : `feature/admin-access-phase-3`, SHA `89d171afd59c5532655c4bbd99ef0c43c765e296`, PR #34.

## 2. Validation CI de la branche d'audit

Sur le SHA `57f4e49ba44d1108ba379109b754a3bc25b8d4c3` :
- Flutter quality checks, run 50478594908 : `flutter pub get` réussi.
- `flutter analyze --no-fatal-infos` échoué avec 37 problèmes, dont deux warnings d'imports inutilisés dans `home_appbar.dart`.
- `flutter test` ignoré.

## 3. Validation CI de la branche Phase 3

Sur le SHA `89d171afd59c5532655c4bbd99ef0c43c765e296` :
- Flutter quality checks, run 50478621919 : `flutter pub get` réussi.
- `flutter analyze --no-fatal-infos` échoué avec les mêmes deux warnings bloquants d'imports inutilisés dans `home_appbar.dart` (37 problèmes au total).
- `flutter test` ignoré.

Lien : https://github.com/baraka-cmd/LogeFacile_Mobile/actions/runs/50478621919

## 4. Résultats

| Critère | État | Réserve |
|---|---|---|
| Référence Git | Partiel | état local non accessible |
| Écrans et navigation | Inventaire statique | parcours et tests widget à exécuter |
| Data/domain/presentation | Cartographie | mappings et providers à compléter |
| Contrats API | Partiel | chaque source administrative doit être reliée |
| Permissions | Écart dashboard identifié | tests par rôle requis |
| Visites admin | Absentes dans l'arbre consulté | API admin absente |
| Inbox support admin | Absente dans l'arbre consulté | endpoints admin absents |
| Commerce hérité | routes et menus désactivés identifiés | non-régression à vérifier |
| `flutter pub get` | Réussi | — |
| `flutter analyze` | Échoué sur audit et Phase 3 | deux warnings d'imports inutilisés |
| `flutter test` | Ignoré | pas de preuve de suite complète |
| Phase 3 access screen | écran de 1540 lignes identifié | Dio, accès direct aux sources, aucun test dédié retrouvé |
| Non-régression owner/tenant | Non démontrée | suite et parcours réels requis |

## 5. Risques prioritaires

- Le dashboard staff est visible sur main avec toute permission `admin.*`, tandis que Laravel demande `admin.reports.view`. La navigation Phase 2 centralisée corrige le mapping, mais sa branche reste divergente.
- Le menu contient des destinations commerciales dont les routes sont désactivées par `RouteGenerator`.
- L'écran d'accès Phase 3 utilise `AdminMarketplaceApi` basé sur Dio et instancie les sources directement dans la page, contrairement à l'architecture et à la contrainte `package:http` retenues pour LogeFacile.
- Aucun écran/provider/source admin de visites ou inbox support n'a été identifié.
- La CI actuelle échoue ; la suite de tests est ignorée.

## 6. Conditions de levée

1. Choisir une baseline Mobile alignée avec la baseline API.
2. Corriger les imports inutilisés dans une branche corrective distincte.
3. Obtenir un workflow vert avec analyse réussie et tests exécutés.
4. Réconcilier les branches Phase 2/3 et intégrer la gestion d'accès dans repository/provider/http.
5. Ajouter les tests de l'écran accès, des sources API et de la matrice de permissions.
6. Tester admin, admin_staff, owner, tenant et visiteur.
7. Valider les parcours sur émulateur/appareil et les contrats contre l'API retenue.

## 7. Décision Git

Aucun merge de la branche d'audit ou de la branche Phase 3 dans main. Les résultats CI Flutter sont rouges ; la Phase 0 n'est pas acceptée.
