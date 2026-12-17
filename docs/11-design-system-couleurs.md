# Design system des couleurs LogeFacile

## Identité de marque

| Rôle | Valeur | Usage |
|---|---|---|
| Blanc | `#FFFFFF` | Fonds et surfaces en mode clair |
| Accent jaune-orangé | `#F4B740` | Actions principales, sélection et progression |
| Noir profond | `#171717` | Typographie, icônes structurantes et surfaces sombres |
| Rouge | `#D92D20` | Erreurs réelles et actions destructives |

Les gris et les variantes douces sont des tons neutres ou des états de ces rôles, pas des couleurs de marque supplémentaires.

## Source de vérité

- `lib/core/constants/app_color_values.dart` contient les valeurs RGB pures. Il ne dépend pas de Flutter et peut être utilisé par les entités qui exposent encore des valeurs hexadécimales.
- `lib/core/constants/app_colors.dart` expose les mêmes valeurs sous forme de `Color` Flutter et définit les tokens sémantiques de présentation.
- `lib/core/theme/app_theme.dart` applique la palette aux composants Material et définit les thèmes clair et sombre.

Les pages et widgets doivent privilégier `Theme.of(context)` et `AppColors`. Les couleurs codées directement dans les widgets sont à éviter.

## Règles d'utilisation

- Propriétaire, locataire et administration partagent le même accent et les mêmes règles.
- Texte noir sur accent jaune-orangé ; éviter le texte blanc sur l'accent.
- Les surfaces de cartes, champs, dialogues et menus sont blanches en mode clair.
- Le mode sombre utilise des surfaces noires et gris neutres, en conservant l'accent et le rouge.
- Les statuts métier ordinaires sont neutres ou accentués doucement. Une visite annulée ou un paiement remboursé n'est pas automatiquement une erreur.
- Le rouge est réservé aux suppressions, erreurs de validation et alertes critiques.
- Les couleurs de marque tierces (Google/Facebook) ne sont pas reproduites dans les contrôles : les icônes sociales restent monochromes.

## Migration

Les anciens tokens sémantiques encore utilisés (`primary`, `success`, `warning`, `info`, etc.) sont temporairement conservés comme points de compatibilité, mais leurs valeurs sont désormais dérivées de la palette LogeFacile. Les nouveaux composants doivent utiliser les noms explicites (`accent`, `danger`, `textSecondary`, `surfaceMuted`, etc.).

Toute suppression de ces points de compatibilité doit être précédée d'une migration exhaustive des références, avec analyse et tests.
