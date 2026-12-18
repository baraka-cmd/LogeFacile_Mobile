# Système d'apparence LogeFacile

## Source de vérité

Le thème est piloté exclusivement par `PreferencesProvider.themeMode` et transmis à `MaterialApp.themeMode`. Les écrans ne doivent pas créer de `ThemeData` local pour changer l'apparence globale.

- `ThemeMode.light` : thème clair.
- `ThemeMode.dark` : thème sombre.
- `ThemeMode.system` : suit la luminosité du système.

Le choix est une préférence locale à l'appareil. Il ne fait pas partie des préférences synchronisées du compte. Il doit donc rester identique lors d'une déconnexion, d'un changement de compte ou d'une reconnexion.

## Rôles de couleur

Utiliser en priorité `Theme.of(context).colorScheme`, `Theme.of(context).textTheme` et `context.semanticColors`.

| Rôle | Clair | Sombre |
|---|---|---|
| Fond de page | `#FFFFFF` | `#121212` |
| Surface / carte | `#FFFFFF` | `#1E1E1E` |
| Surface élevée | `#F2F2F2` | `#292929` |
| Texte principal | `#171717` | `#FFFFFF` |
| Texte secondaire | `#666666` | `#E0E0E0` |
| Texte discret | `#737373` | `#A3A3A3` |
| Bordure | `#E7E7E7` | `#383838` |
| Accent de marque | `#F4B740` | `#F4B740` |
| Danger | `#D92D20` | `#D92D20` |

Les surfaces et les couleurs de texte ne doivent pas être inversées mécaniquement. Le texte sur l'accent utilise `onPrimary` (texte foncé), pas du blanc.

## Couleurs sémantiques

Les états métier doivent utiliser `context.semanticColors` ou les rôles de `ColorScheme` :
- succès / disponible / confirmé ;
- avertissement / en attente ;
- information ;
- danger / erreur / suppression.

Un statut doit toujours rester compréhensible par son libellé ou son icône, pas uniquement par sa couleur.

## Règles d'implémentation

- Ne pas utiliser `Colors.white` ou `Colors.black` pour le fond ou le texte d'un composant ordinaire.
- Préférer `colorScheme.surface`, `surfaceContainerHigh`, `onSurface`, `onSurfaceVariant`, `outlineVariant`.
- Les boutons de marque utilisent l'accent jaune et un texte foncé.
- Les photos des logements conservent leurs couleurs originales.
- Les graphiques utilisent des axes, légendes, grilles et séries contrastés.
- Les placeholders, erreurs, dialogues, feuilles modales et menus doivent utiliser le thème courant.
- Les composants qui affichent des couleurs métier (statuts, notes, danger) doivent s'appuyer sur les rôles sémantiques.

## Accessibilité

Cible : WCAG 2.2 AA pour les textes et éléments informatifs.
- Contraste du texte normal : au moins 4,5:1.
- Grand texte : au moins 3:1.
- Ne pas utiliser une couleur comme seul moyen d'indiquer un état.

Les tests `test/core/theme/app_theme_test.dart` contrôlent les palettes, les contrastes principaux et des composants communs. Ils ne remplacent pas une inspection visuelle complète sur Android, sur plusieurs tailles d'écran et dans les parcours de chaque rôle.

## État de migration

Le socle Material 3, les préférences locales, les navigations partagées, les écrans principaux d'annonces/visites/avis et plusieurs éléments d'administration ont été adaptés. Les écrans historiques hérités de SHOPPRO qui contiennent encore des couleurs explicites doivent être migrés progressivement vers les rôles du thème avant de pouvoir certifier que chaque pixel de chaque écran est entièrement thématisé.
