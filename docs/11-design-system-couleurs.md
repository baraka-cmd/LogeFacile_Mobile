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

## Contraste et accessibilité

Les combinaisons destinées au texte courant respectent le seuil WCAG AA de 4,5:1 :
- Noir profond sur accent : environ 9,98:1.
- Blanc sur rouge destructif : environ 4,83:1.
- Texte secondaire sur blanc : environ 5,74:1.
- Texte clair du mode sombre sur surface sombre : environ 14,24:1.

Le texte muted reste réservé aux informations secondaires, aux icônes non essentielles et aux états désactivés. Il ne doit pas porter seul une information indispensable.

Les tests `test/core/theme/app_theme_test.dart` vérifient ces contrastes et les couleurs de composants partagés.

## Dégradés et graphiques

Un dégradé n'est autorisé que s'il utilise exclusivement les tokens `AppColors` de la palette (accent, variantes tonales, blanc, noir et neutres). Les fonds de type hero utilisent `AppColors.heroGradient` (noir vers surface sombre) avec du texte blanc ; les dégradés d'accent utilisent du texte noir. Il ne doit jamais réintroduire du bleu, du vert, du violet ou du corail. Les graphiques utilisent l'accent et des neutres ; les couleurs ne doivent pas devenir le seul moyen de distinguer les séries.

## Règle de migration des entités

Les entités domaine ne doivent pas importer Flutter ni créer de `Color`. Lorsqu'une entité expose encore une valeur hexadécimale pour compatibilité, elle doit référencer `AppColorValues`, qui reste indépendant de Flutter.
