# Inventaire de décision initial — administration LogeFacile Mobile

**Référence :** branche `main`, SHA `022de500b2fb6e2fe4fdc033c651a4fcc8f800f7`.  
**Statuts provisoires :** fondés sur l'arbre et les fichiers consultés, pas sur un test fonctionnel.

| Domaine | État observé | Décision provisoire | Travail avant décision définitive |
|---|---|---|---|
| Dashboard | Écran et client LogeFacile existants | Conservée avec adaptation | Vérifier indicateurs, états partiels et actualisation |
| Utilisateurs | Écrans, provider, source API | Conservée avec adaptation | Pagination, permissions, détails et statuts |
| Annonces | Détail et API list/detail/modération | À compléter | Écran liste, filtres, historique et permissions |
| Visites admin | Domaine utilisateur existant, écran admin non identifié | À construire après audit | Réutiliser le cycle métier API, définir les interventions autorisées |
| Avis / signalements | Écrans admin et endpoints de signalement présents | Conservée avec adaptation | Contrat, permissions, décisions, historique |
| Assistance admin | Support utilisateur existant, inbox admin non identifiée | À compléter / concevoir | Distinguer tickets et messagerie privée |
| KYC propriétaire | Écran admin KYC existant | À adapter | Confirmer le modèle propriétaire vs vendeur et l'accès aux documents |
| Accès et audit | Écrans existants | À compléter | Aligner permissions affichées et backend |
| Notifications / campagnes | Écrans et sources existants | Conservée avec adaptation | Distinguer enregistrement, push et livraison réelle |
| Commerce historique | Plusieurs écrans encore dans le menu | À désactiver après vérification | Références routes, appels, tests et dépendances |
| Navigation | Drawer et routes existants | Conservée avec adaptation | Retirer les destinations commerciales seulement après cartographie |

Aucun code applicatif n'est modifié pendant la Phase 0. Les décisions définitives attendent la matrice API–Flutter complète et les tests.
