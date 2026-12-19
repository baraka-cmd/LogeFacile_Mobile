# Phase 12 — Gestion des contenus LogeFacile (Flutter)

## Principes d'intégration

Flutter consomme les endpoints Laravel existants. Il ne décide pas de l'audience autorisée et n'expose pas de paramètre de rôle pour contourner les règles serveur. Les appels FAQ publics utilisent le client HTTP authentifié existant afin que Sanctum puisse résoudre le compte courant.

## FAQ

- Le backoffice utilise `AdminFaqScreen` et `AdminGovernanceApi` pour la liste, la recherche locale, les filtres, les catégories, les audiences, les statuts et la réorganisation.
- La liste administrative consomme la pagination Laravel et propose un chargement progressif des pages.
- Les actions de publication/dépublication sont transmises à l'API ; les contenus publiés sont filtrés par audience côté backend.
- Les espaces locataire et propriétaire consomment `SupportApi` ; les données ne sont pas codées en dur.

## Documents légaux

- Le backoffice gère les métadonnées, l'audience, l'exigence d'acceptation, les brouillons, la soumission, les corrections, l'approbation, la programmation, la publication et l'historique.
- Une note de correction est affichée à l'éditeur sur la version renvoyée en brouillon.
- Les documents utilisateurs sont rendus dans les écrans Conditions, Confidentialité et Bibliothèque.
- Le bouton d'acceptation apparaît uniquement si la version l'exige, n'est pas déjà acceptée et qu'un utilisateur est authentifié.
- L'acceptation est envoyée au serveur avec l'identifiant et la version courante ; le résultat est ensuite rechargé depuis l'API.
- Le cache hors ligne ne conserve que les documents d'audience commune. L'état `isAccepted`, propre à un compte, est réinitialisé dans les lectures du cache partagé pour éviter de réutiliser l'acceptation d'un autre compte.

## Bannières

- Le backoffice gère les médias, le texte alternatif, l'audience, la position, les dates, la priorité et les destinations via les endpoints administratifs. La liste comporte des filtres serveur par position, audience et statut (publiée, planifiée, expirée ou brouillon/désactivée), ainsi qu'un chargement progressif des pages. Les cartes affichent la période, l'audience et la priorité ; le formulaire permet aussi de régler l'ordre de priorité et de planifier la diffusion par dates.
- Les écrans publics consomment uniquement les bannières renvoyées par l'API pour leur position et leur audience.
- Flutter n'envoie plus d'audience choisie par le client comme autorité de filtrage.
- Les images indisponibles et erreurs réseau disposent d'un rendu de repli.

## Contrat API

Les modèles Flutter reflètent les champs exposés par les Resources Laravel, notamment les audiences FAQ, les dates et statuts des documents, `requires_acceptance`, `is_accepted` et le texte alternatif des bannières. Les changements de workflow restent des actions explicites sur l'API ; les formulaires ne simulent jamais un succès local.
