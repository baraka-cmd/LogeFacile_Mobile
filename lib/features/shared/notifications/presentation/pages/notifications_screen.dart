// ============================================
// ÉCRAN DES NOTIFICATIONS - VERSION PREMIUM
// ============================================
// Affiche la liste avec filtres, groupement par
// date et actions. Design LogeFacile.
// ============================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../../shared/widgets/navigation/logefacile_drawer.dart';
import '../../../../../shared/widgets/navigation/logefacile_bottom_navigation.dart';
import '../providers/notification_provider.dart';
import '../widgets/notification_card.dart';
import '../widgets/empty_notifications.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadNotifications();
    });
  }

  // ============================================
  // CHARGEMENT
  // ============================================

  Future<void> _loadNotifications() async {
    final provider = context.read<NotificationProvider>();
    await provider.loadNotifications();
  }

  // ============================================
  // FILTRAGE
  // ============================================

  List<dynamic> _getFilteredNotifications(NotificationProvider provider) {
    switch (_selectedFilter) {
      case 'unread':
        return provider.unreadNotifications;
      case 'order':
        return provider.getSystemNotifications();
      case 'promotion':
        return provider.getPromotionNotifications();
      case 'price_alert':
        return provider.getPriceAlertNotifications();
      default:
        return provider.activeNotifications;
    }
  }

  // ============================================
  // BUILD
  // ============================================

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final showGlobalNavigation = auth.isOwner || auth.isTenant;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      drawer: showGlobalNavigation ? const LogeFacileDrawer() : null,
      bottomNavigationBar: showGlobalNavigation
          ? const LogeFacileBottomNavigation()
          : null,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        leading: showGlobalNavigation
            ? Builder(
                builder: (drawerContext) => IconButton(
                  tooltip: 'Ouvrir le menu',
                  onPressed: () => Scaffold.of(drawerContext).openDrawer(),
                  icon: Icon(Icons.menu_rounded),
                ),
              )
            : IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  Icons.arrow_back_ios,
                  color: Theme.of(context).colorScheme.onSurface,
                  size: 20,
                ),
              ),
        title: Consumer<NotificationProvider>(
          builder: (context, provider, child) {
            return Text(
              provider.isEmpty
                  ? 'Notifications'
                  : 'Notifications (${provider.unreadCount})',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            );
          },
        ),
        actions: [
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.unreadCount == 0) {
                return const SizedBox.shrink();
              }
              return IconButton(
                onPressed: () => provider.markAllAsRead(),
                icon: Icon(
                  Icons.done_all,
                  color: Theme.of(context).colorScheme.primary,
                  size: 22,
                ),
                tooltip: 'Tout marquer comme lu',
              );
            },
          ),
          Consumer<NotificationProvider>(
            builder: (context, provider, child) {
              if (provider.isEmpty) return const SizedBox.shrink();
              return IconButton(
                onPressed: () => _showClearDialog(provider),
                icon: Icon(
                  Icons.delete_outline,
                  color: Theme.of(context).colorScheme.error,
                  size: 22,
                ),
                tooltip: 'Tout effacer',
              );
            },
          ),
        ],
      ),
      body: Consumer<NotificationProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return Center(
              child: CircularProgressIndicator(
                color: Theme.of(context).colorScheme.primary,
              ),
            );
          }

          if (provider.isEmpty) {
            return const EmptyNotifications();
          }

          final filteredNotifications = _getFilteredNotifications(provider);

          return Column(
            children: [
              // ============================================
              // CHIPS DE FILTRES
              // ============================================
              _buildFilterChips(provider),

              const SizedBox(height: 10),

              // ============================================
              // LISTE DES NOTIFICATIONS
              // ============================================
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadNotifications,
                  color: Theme.of(context).colorScheme.primary,
                  child: filteredNotifications.isEmpty
                      ? const EmptyNotifications()
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          itemCount: filteredNotifications.length,
                          itemBuilder: (context, index) {
                            final notification = filteredNotifications[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: NotificationCard(
                                notification: notification,
                                onTap: () {
                                  if (!notification.isRead) {
                                    provider.markAsRead(notification.id);
                                  }
                                  _navigateToDestination(notification);
                                },
                                onDelete: () {
                                  _handleDelete(provider, notification.id);
                                },
                                onMarkUnread: notification.isRead
                                    ? () =>
                                          provider.markAsUnread(notification.id)
                                    : null,
                              ),
                            );
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ============================================
  // CHIPS DE FILTRES
  // ============================================

  Widget _buildFilterChips(NotificationProvider provider) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
        children: [
          _buildChip(
            label: 'Toutes',
            count: provider.totalCount,
            isSelected: _selectedFilter == 'all',
            onTap: () {
              setState(() {
                _selectedFilter = 'all';
              });
            },
          ),
          const SizedBox(width: 8),
          _buildChip(
            label: 'Non lues',
            count: provider.unreadCount,
            isSelected: _selectedFilter == 'unread',
            color: Theme.of(context).colorScheme.primary,
            onTap: () {
              setState(() {
                _selectedFilter = 'unread';
              });
            },
          ),
        ],
      ),
    );
  }

  // ============================================
  // CHIP DE FILTRE
  // ============================================

  Widget _buildChip({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
    Color? color,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final chipColor = color ?? scheme.primary;
    final selectedForeground = chipColor == scheme.error
        ? scheme.onError
        : chipColor == scheme.primary
        ? scheme.onPrimary
        : Colors.white;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? chipColor : scheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? chipColor : scheme.outlineVariant,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: chipColor.withValues(alpha: 0.25),
                    blurRadius: 5,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? selectedForeground : scheme.onSurface,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: isSelected
                      ? selectedForeground.withValues(alpha: 0.16)
                      : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? selectedForeground
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ============================================
  // NAVIGATION SELON LE TYPE
  // ============================================

  void _navigateToDestination(dynamic notification) {
    if (!notification.isActionable) return;

    if (notification.type == 'chat') {
      final conversationUuid = notification.targetType == 'conversation'
          ? notification.targetId
          : null;
      Navigator.of(context).pushNamed(
        conversationUuid == null ? '/messages' : '/messages/conversation',
        arguments: conversationUuid == null
            ? null
            : {'conversation_uuid': conversationUuid},
      );
      return;
    }

    final route = notification.navigationRoute;
    final arguments = {
      if (notification.targetType == 'listing')
        'listingId': int.tryParse(notification.targetId ?? '') ?? 0,
    };

    if (arguments.isNotEmpty) {
      Navigator.of(context).pushNamed(route, arguments: arguments);
    } else {
      Navigator.of(context).pushNamed(route);
    }
  }

  // ============================================
  // SUPPRESSION AVEC ANNULATION
  // ============================================

  Future<void> _handleDelete(
    NotificationProvider provider,
    int notificationId,
  ) async {
    final success = await provider.removeNotification(notificationId);

    if (!mounted || !success) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Notification supprimée',
          style: TextStyle(fontFamily: 'Poppins', fontSize: 13),
        ),
        backgroundColor: Theme.of(context).colorScheme.inverseSurface,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        action: SnackBarAction(
          label: 'ANNULER',
          textColor: Theme.of(context).colorScheme.error,
          onPressed: () {
            provider.undoLastAction();
          },
        ),
      ),
    );
  }

  // ============================================
  // DIALOG TOUT EFFACER
  // ============================================

  void _showClearDialog(NotificationProvider provider) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Tout effacer ?',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          content: Text(
            'Toutes les notifications seront supprimées.',
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Annuler',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await provider.clearAll();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Effacer',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
