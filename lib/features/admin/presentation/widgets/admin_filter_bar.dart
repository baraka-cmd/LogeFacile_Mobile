// ============================================
// WIDGET : AdminFilterBar
// ============================================
// Barre de filtres réutilisable pour les écrans admin.
// Design moderne avec chips de filtres et dropdowns.
//
// Structure :
// - Filtres sous forme de chips
// - Dropdowns pour les filtres à options
// - Bouton "Effacer" si des filtres sont actifs
// - Compteur de filtres actifs
// ============================================

// ============================================
// IMPORTS
// ============================================

// Flutter
import 'package:flutter/material.dart';

// Core
import '../../../../core/constants/app_colors.dart';

// ============================================
// MODÈLE DE FILTRE
// ============================================

/// Définition d'un filtre
class AdminFilterItem {
  /// Libellé du filtre
  final String label;

  /// Icône du filtre
  final IconData icon;

  /// Valeur actuelle (null = aucun filtre)
  final String? value;

  /// Options possibles (si dropdown)
  final List<AdminFilterOption>? options;

  /// Callback quand la valeur change
  final ValueChanged<String?> onChanged;

  const AdminFilterItem({
    required this.label,
    required this.icon,
    this.value,
    this.options,
    required this.onChanged,
  });
}

/// Option d'un filtre dropdown
class AdminFilterOption {
  /// Valeur de l'option
  final String value;

  /// Libellé affiché
  final String label;

  /// Icône optionnelle
  final IconData? icon;

  const AdminFilterOption({
    required this.value,
    required this.label,
    this.icon,
  });
}

// ============================================
// WIDGET PRINCIPAL
// ============================================

/// Barre de filtres générique.
///
/// Affiche :
/// - Des chips de filtres simples (toggle)
/// - Des dropdowns pour les filtres à options
/// - Un bouton Effacer si des filtres sont actifs
class AdminFilterBar extends StatelessWidget {
  // ============================================
  // PROPRIÉTÉS
  // ============================================

  /// Liste des filtres
  final List<AdminFilterItem> filters;

  /// Callback pour effacer tous les filtres
  final VoidCallback? onClearAll;

  /// Vrai si au moins un filtre est actif
  final bool hasActiveFilters;

  // ============================================
  // CONSTRUCTEUR
  // ============================================

  const AdminFilterBar({
    super.key,
    required this.filters,
    this.onClearAll,
    this.hasActiveFilters = false,
  });

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppColors.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 600;
          final filterWidgets = filters.asMap().entries.map((entry) {
            return _buildFilterItem(context, entry.value);
          }).toList();
          final clearButton = hasActiveFilters && onClearAll != null
              ? TextButton.icon(
                  onPressed: onClearAll,
                  icon: const Icon(Icons.close, size: 14, color: AppColors.error),
                  label: const Text(
                    'Effacer',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppColors.error,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  ),
                )
              : const SizedBox.shrink();

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.filter_list,
                      size: 18,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Filtres',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const Spacer(),
                    if (hasActiveFilters) ...[
                      Text(
                        'Actifs',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context).colorScheme.primary,
                            ),
                      ),
                      const SizedBox(width: 4),
                    ],
                    if (hasActiveFilters && onClearAll != null) clearButton,
                  ],
                ),
                if (filterWidgets.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: filterWidgets,
                  ),
                ],
              ],
            );
          }

          return Row(
            children: [
              Icon(
                Icons.filter_list,
                size: 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: filters.asMap().entries.map((entry) {
                      return Padding(
                        padding: EdgeInsets.only(
                          right: entry.key < filters.length - 1 ? 8 : 0,
                        ),
                        child: _buildFilterItem(context, entry.value),
                      );
                    }).toList(),
                  ),
                ),
              ),
              if (hasActiveFilters && onClearAll != null) ...[
                const SizedBox(width: 8),
                clearButton,
              ],
            ],
          );
        },
      ),
    );
  }

  // ============================================
  // WIDGETS INTERNES
  // ============================================

  /// Construit un filtre individuel.
  Widget _buildFilterItem(BuildContext context, AdminFilterItem filter) {
    // Si le filtre a des options → dropdown
    if (filter.options != null && filter.options!.isNotEmpty) {
      return _buildDropdownFilter(context, filter);
    }

    // Sinon → chip toggle
    return _buildChipFilter(context, filter);
  }

  /// Construit un filtre dropdown.
  Widget _buildDropdownFilter(BuildContext context, AdminFilterItem filter) {
    final isActive = filter.value != null;

    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: isActive ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: filter.value,
          isDense: true,
          hint: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                filter.icon,
                size: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                filter.label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          items: [
            // Option "Tous"
            DropdownMenuItem<String>(
              value: null,
              child: Text(
                'Tous',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  color: filter.value == null
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : AppColors.primaryDark,
                ),
              ),
            ),
            // Options
            ...filter.options!.map((option) {
              return DropdownMenuItem<String>(
                value: option.value,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (option.icon != null) ...[
                      Icon(option.icon, size: 14, color: Theme.of(context).colorScheme.onSurfaceVariant),
                      const SizedBox(width: 4),
                    ],
                    Text(
                      option.label,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
          onChanged: filter.onChanged,
          icon: Icon(
            Icons.keyboard_arrow_down,
            size: 16,
            color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 12,
            color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  /// Construit un filtre chip (toggle).
  Widget _buildChipFilter(BuildContext context, AdminFilterItem filter) {
    final isActive = filter.value != null && filter.value == 'active';

    return Material(
      color: isActive ? Theme.of(context).colorScheme.primaryContainer : Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: () {
          filter.onChanged(isActive ? null : 'active');
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isActive ? AppColors.primaryDark : Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                filter.icon,
                size: 14,
                color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                filter.label,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isActive ? Theme.of(context).colorScheme.onPrimaryContainer : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (isActive) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.check,
                  size: 14,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}