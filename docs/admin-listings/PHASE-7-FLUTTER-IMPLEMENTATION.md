# Phase 7 — Administration Flutter des annonces

## Écrans intégrés

- L'onglet Annonces du tableau de bord administratif présente les statistiques, la recherche, les filtres, le tri, les dates, le cycle de vie et la pagination serveur.
- La fiche administrative affiche séparément publication, disponibilité, modération et archivage, ainsi que les photos, le propriétaire, son état de vérification, les compteurs de visites/avis/signalements et l'historique avant/après.
- La boîte de réception des signalements permet la recherche, les filtres, l'affectation, la résolution, le classement sans suite et la pagination.
- Les décisions de modération permettent de déclarer conforme, signaler, mettre en examen, retirer temporairement/définitivement et rétablir. Plusieurs signalements peuvent être associés à une même décision.

## Sécurité d'interface

Les permissions administratives sont utilisées pour masquer les actions et sections non autorisées. Ces contrôles améliorent l'expérience, mais Laravel reste l'autorité : chaque route vérifie la permission et l'état métier côté serveur.

## Cohérence propriétaire

Le modèle Flutter distingue la publication réelle de la visibilité publique. Une annonce publiée mais en attente, signalée, en examen ou retirée n'est pas présentée comme publiquement disponible. Le propriétaire peut toutefois encore la dépublier ou gérer sa disponibilité. La publication d'une nouvelle annonce reste bloquée jusqu'à l'approbation administrative.

## Validation attendue

La validation finale est réalisée par l'analyse Flutter et l'ensemble des tests Flutter, ainsi que par les tests API sur MariaDB 10.4. Les contrôles CI doivent être verts avant toute fusion.
