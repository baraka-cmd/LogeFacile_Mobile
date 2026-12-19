# Phase 11 — Interface Flutter des notifications LogeFacile

## Composants réutilisés

La branche conserve les écrans, API HTTP, modèles et providers d'administration existants. Aucun second centre de notifications n'est ajouté.

## Centre de notifications

- Filtres par visites, annonces, avis signalés et support.
- Filtres lecture / non-lues / archivées conservés.
- Les catégories sont déterminées par les références métier renvoyées par l'API; le stockage conserve le type de notification déjà existant.
- Les détails et actions restent protégés par les permissions de l'API.

## Campagnes

- Formulaire avec nom interne, titre, message et audience.
- Prévisualisation serveur du nombre correspondant, admissible et exclu.
- Soumission à approbation pour l'audience globale.
- Approbation distincte du créateur.
- Envoi, programmation, annulation et reprise des seuls destinataires en échec.
- Liste paginée et recherchable côté serveur.
- Détail de campagne avec compteurs réels, historique administratif et gestion paginée des destinataires (recherche, statut, canal), uniquement avec la permission dédiée.
- Interface signale explicitement que seul le canal intégré à l'application est activé.

## Limites honnêtes

- Aucun push FCM n'est déclaré actif dans cette branche.
- Aucun email/SMS n'est proposé comme canal fonctionnel.
- L'association/rotation des tokens d'appareils push n'est pas activée ici.
- L'exécution Flutter (analyse statique, tests widget et compilation) doit être confirmée par CI avant fusion.
