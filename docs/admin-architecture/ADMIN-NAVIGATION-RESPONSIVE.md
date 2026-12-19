# Navigation administrative responsive LogeFacile

- Statut : implémentation Phase 2 en cours de validation
- Branche : `feat/admin-navigation-phase-2`

## Téléphone — moins de 600 px

- Barre inférieure construite depuis les destinations principales autorisées.
- Si aucune destination principale n'est autorisée, la barre inférieure est masquée ; le Drawer reste disponible depuis l'AppBar.
- Drawer complet pour les autres modules autorisés.
- « Plus » n'est affiché que s'il existe d'autres destinations accessibles.
- La barre ne réserve pas de place à un module sans permission.
- La recherche du Drawer filtre uniquement les destinations déjà autorisées.

## Tablette — 600 à 1023 px

- Sidebar compacte, icônes et infobulles.
- Pas de barre inférieure mobile.
- Le contenu reste dans la zone flexible disponible.

## Ordinateur — à partir de 1024 px

- Sidebar développée avec groupes et libellés.
- Pas de Drawer ni de barre inférieure.
- Le contenu utilise l'espace restant.

## État actif

Le Drawer, la Sidebar et la barre inférieure s'appuient sur les routes du catalogue central. Les routes de détail sont associées à leur destination par préfixe (par exemple le détail d'une annonce reste dans la destination Annonces).

## Déconnexion

Le Scaffold fournit une confirmation, appelle `AuthProvider.logout()`, puis remplace la pile de navigation par l'écran de connexion. Un callback spécifique peut remplacer ce comportement si un écran en a réellement besoin.

## Validation à exécuter

- Téléphone étroit (320 px) et largeur standard.
- Tablette portrait/paysage.
- Ordinateur et fenêtre redimensionnée.
- Personnel avec une seule permission.
- Personnel sans permission.
- Session absente ou compte inactif.
- Drawer, recherche, fermeture après sélection et déconnexion.
