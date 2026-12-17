# Phase 1 - Preparation LogeFacile

## Git

- Remote source: `shoppro-upstream`.
- Branche de travail: `logefacile-phase-1`.
- Aucun depot LogeFacile GitHub n'est configure tant que l'utilisateur n'a pas fourni les URLs.

## Backend

- PHP: 8.6.0.
- Composer: 2.11.3.
- Laravel: depannage confirme apres installation de `vendor`.
- Base cible: une base locale `logefacile`, distincte de toute base SHOPPRO.
- Les migrations ne sont lancees qu'apres validation explicite de la base cible.
- Aucun fichier `.env` n'est publie dans Git.

## Mobile

- Package Dart attendu: `logefacile`.
- Identite visible: LogeFacile.
- Android: namespace/applicationId `com.logefacile.app`.
- iOS: bundle LogeFacile a configurer.
- Web: nom, titre et manifest a remplacer.
- API centralisee avec variable `LOGEFACILE_API_BASE_URL`.
- `package:http` utilise comme dependance obligatoire.
