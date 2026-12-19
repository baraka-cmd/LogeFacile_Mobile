import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../navigation/admin_navigation_config.dart';
import '../../navigation/admin_navigation_resolver.dart';

/// Barre inférieure mobile construite à partir des destinations autorisées.
class AdminBottomNavBar extends StatelessWidget {
  final String currentRoute;
  final ValueChanged<String>? onNavigate;
  final int notificationCount;

  const AdminBottomNavBar({
    super.key,
    required this.currentRoute,
    this.onNavigate,
    this.notificationCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final allItems = [
      for (final group in AdminNavigationResolver.resolve(user))
        ...group.items,
    ];
    if (allItems.isEmpty) return const SizedBox.shrink();

    final primary = AdminNavigationResolver.bottomItems(user).take(4).toList();
    if (primary.isEmpty) return const SizedBox.shrink();
    final primaryIds = primary.map((item) => item.id).toSet();
    final hasMore = allItems.any((item) => !primaryIds.contains(item.id));
    final destinations = <_BottomDestination>[
      for (final item in primary) _BottomDestination(item: item),
      if (hasMore) const _BottomDestination.more(),
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          for (final destination in destinations)
            Expanded(
              child: _buildItem(context, destination),
            ),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, _BottomDestination destination) {
    final item = destination.item;
    final isMore = destination.isMore;
    final isActive = isMore
        ? false
        : item!.matchesRoute(currentRoute);
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => onNavigate?.call(isMore ? '' : item!.routeName),
        child: Semantics(
          button: true,
          selected: isActive,
          label: isMore ? 'Plus' : item!.label,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: isActive ? 46 : 40,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isActive
                            ? colorScheme.primaryContainer
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        isMore
                            ? Icons.more_horiz_rounded
                            : item!.icon,
                        size: 21,
                        color: isActive
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (isMore && notificationCount > 0)
                      Positioned(
                        top: -5,
                        right: -7,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          child: Text(
                            notificationCount > 99 ? '99+' : '$notificationCount',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isMore ? 'Plus' : item!.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                    color: isActive
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomDestination {
  final AdminNavigationItem? item;
  final bool isMore;

  const _BottomDestination({required this.item}) : isMore = false;

  const _BottomDestination.more() : item = null, isMore = true;
}
