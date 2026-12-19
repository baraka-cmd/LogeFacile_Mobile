# Phase 13 — Audit Flutter initial du centre de paramètres

Date : 2026-12-19  
Branche : `feature/phase-13-settings-center`  
Base : `feature/phase-12-content-management`

## Composants existants

- Écran : `lib/features/admin/presentation/pages/admin_settings_screen.dart`
- Provider : `lib/features/admin/presentation/providers/admin_setting_provider.dart`
- Entité : `lib/features/admin/domain/entities/admin_setting.dart`
- Modèle : `lib/features/admin/data/models/admin_setting_model.dart`
- Contrat repository : `lib/features/admin/domain/repositories/admin_setting_repository.dart`
- Implémentation repository : `lib/features/admin/data/repositories/admin_setting_repository_impl.dart`
- Client API : `lib/features/admin/data/sources/admin_setting_api.dart`

## Constatations

1. Le client API utilise `ApiClient.sendAuthenticatedHttp` et le package `http` ; il ne faut pas introduire un nouveau client réseau.
2. Le provider charge les paramètres groupés et recharge les valeurs après une modification réussie.
3. L'écran filtre localement les paramètres avec un ensemble fixe de clés.
4. L'écran déduit le droit de modification avec `isAdmin` ou `admin.settings.update`, sans exploiter une permission propre à chaque paramètre.
5. L'historique est demandé par clé, mais le bouton d'historique n'est proposé que pour une clé codée en dur.
6. Les types existants couvrent texte, entier, décimal, booléen, JSON, tableau et fichier.
7. Le cache local des paramètres doit rester réservé aux données administratives autorisées et ne doit jamais devenir une source d'autorité métier.

## Décision

Conserver le feature admin et ses couches existantes. Les métadonnées de domaine, type, description, permission, sensibilité et effet doivent venir du backend. Le serveur demeure l'autorité sur les permissions, la validation et l'application des règles.
