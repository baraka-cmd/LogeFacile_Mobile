# Phase 0 — Baseline et périmètre de l'audit Flutter

**État :** audit documentaire approfondi en cours — non accepté.  
**Règle :** aucune modification du code applicatif, aucun merge dans main pendant la Phase 0.

## Références Git courantes

- Dépôt : https://github.com/baraka-cmd/LogeFacile_Mobile
- Branche par défaut `logefacile-phase-1` : `3239ac812c7c9f27a7b85a2ee826f28bf7efa029`.
- `main` : `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.
- Release historique : `release/logefacile-mobile-complete-2026-12-18` — `7a503550605c055e1e153898cbc353e95eb5dc73`.
- Branche d'audit : `audit/admin-phase-0`.

## Comparaisons Git courantes

| Branche comparée | Base | Avance | Retard | Diff / statut |
|---|---|---:|---:|---|
| `logefacile-phase-1` | main | 4 | 7 | diverge ; documentation fonctionnelle et autres commits |
| `release/logefacile-mobile-complete-2026-12-18` | main | 324 | 636 | très divergente |
| `feat/admin-navigation-phase-2` | phase-1 | 73 | 3 | PR #32 vers phase-1, 46 fichiers (+1463/-1144), tests en échec |
| `feature/admin-access-phase-3` | phase-1 | 12 | 3 | PR #34 vers main, 10 fichiers (+715/-274), analyse Flutter rouge |
| `docs/admin-functional-organization-2026-12-19` | main | 2 | 7 | PR #30 documentaire |

La branche par défaut a avancé de `47d8cf...` à `3239ac...` pendant la période d'audit. Le SHA ancien ne doit plus être utilisé comme base courante.

## Comparaison des étapes administratives

### Phase 2 Mobile

La branche `feat/admin-navigation-phase-2` centralise le catalogue de navigation, les permissions, le Drawer/Sidebar/BottomNav et le Scaffold responsive. Sa CI est rouge : test du libellé `Journaux d’audit` introuvable, overflow de 106 px sur l'écran utilisateurs en viewport compact, 224 tests réussis et 2 échoués ; analyse Flutter également en échec. Détails : `13-admin-navigation-phase-2-review.md`.

### Phase 3 Mobile

La branche `feature/admin-access-phase-3` modifie l'écran d'accès, le dashboard, le provider, le drawer et les routes. Sa CI sur `89d171a...` échoue à l'analyse Flutter avec deux warnings d'imports inutilisés dans `home_appbar.dart`; les tests sont ignorés. L'écran d'accès utilise Dio et instancie les sources directement dans la page. Détails : `12-admin-access-phase-3-review.md`.

### Divergence

La Phase 2 est 73 commits en avance et 3 en retard par rapport à la branche par défaut courante. La Phase 3 est 12 commits en avance et 3 en retard par rapport à cette même base. Il faut sélectionner une baseline commune et réconcilier les modifications avant tout merge.

## Protection Git

Les objets branches consultés indiquent `protected:false` pour main et les branches visibles. La lecture détaillée de l'endpoint de protection a retourné 403 ; les règles fines ne sont pas accessibles. Il faut activer des protections de branche avant la livraison finale.

## Limites de la baseline

Main et la branche par défaut sont divergentes. Main sert de référence d'observation, mais la branche par défaut contient des commits non présents sur main. Le choix de la base cible doit être explicite.

Aucun merge et aucune modification Flutter applicative n'ont été effectués dans cette branche d'audit.
