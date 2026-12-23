// ============================================
// IMPLÉMENTATION DU REPOSITORY DES NOTIFICATIONS - PREMIUM
// ============================================
// Gère la logique métier avec stockage local,
// upsert, archivage et synchronisation.
// ============================================

import 'package:flutter/foundation.dart';
import '../../domain/entities/app_notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../sources/notification_api.dart';
import '../sources/notification_local_data_source.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationLocalDataSource _localDataSource;
  final NotificationApi _api;

  NotificationRepositoryImpl({
    NotificationLocalDataSource? localDataSource,
    NotificationApi? api,
  }) : _localDataSource = localDataSource ?? NotificationLocalDataSource(),
       _api = api ?? NotificationApi();

  // ============================================
  // LECTURE
  // ============================================

  @override
  Future<List<AppNotification>> getNotifications() async {
    try {
      return await syncWithBackend();
    } catch (error) {
      final cached = await _localDataSource.getNotifications();
      if (cached.isEmpty) rethrow;
      debugPrint(
        '⚠️ Notifications API indisponible, cache local utilisé: $error',
      );
      cached.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return cached;
    }
  }

  @override
  Future<List<AppNotification>> getActiveNotifications() async {
    final notifications = await getNotifications();
    return notifications.where((n) => !n.isArchived).toList();
  }

  @override
  Future<List<AppNotification>> getArchivedNotifications() async {
    final notifications = await getNotifications();
    return notifications.where((n) => n.isArchived).toList();
  }

  @override
  Future<AppNotification?> getNotificationById(int notificationId) async {
    final notifications = await getNotifications();
    for (final notification in notifications) {
      if (notification.id == notificationId) {
        return notification;
      }
    }
    return null;
  }

  @override
  Future<List<AppNotification>> getUnreadNotifications() async {
    final notifications = await getNotifications();
    return notifications.where((n) => !n.isRead && !n.isArchived).toList();
  }

  @override
  Future<List<AppNotification>> getNotificationsByType(String type) async {
    final notifications = await getNotifications();
    return notifications.where((n) => n.type == type).toList();
  }

  @override
  Future<List<AppNotification>> getRecentNotifications({int limit = 10}) async {
    final notifications = await getNotifications();
    return notifications.take(limit).toList();
  }

  @override
  Future<int> getUnreadCount() async {
    try {
      // The backend provides an aggregate endpoint; do not download the list
      // merely to render the unread badge in the profile.
      return await _api.getUnreadCount();
    } catch (_) {
      final cached = await _localDataSource.getNotifications();
      return cached.where((notification) =>
          !notification.isRead && !notification.isArchived).length;
    }
  }

  @override
  Future<int> getTotalCount() async {
    final notifications = await getNotifications();
    return notifications.length;
  }

  // ============================================
  // CRÉATION (UPSERT)
  // ============================================

  @override
  Future<List<AppNotification>> addNotification(
    AppNotification notification,
  ) async {
    return await upsertNotification(notification);
  }

  @override
  Future<List<AppNotification>> addNotifications(
    List<AppNotification> newNotifications,
  ) async {
    var notifications = await getNotifications();

    for (final notification in newNotifications) {
      final index = notifications.indexWhere((n) => n.id == notification.id);
      if (index >= 0) {
        notifications[index] = notification;
      } else {
        notifications.add(notification);
      }
    }

    await _localDataSource.saveNotifications(notifications);
    return notifications;
  }

  @override
  Future<List<AppNotification>> upsertNotification(
    AppNotification notification,
  ) async {
    final notifications = await getNotifications();
    final index = notifications.indexWhere((n) => n.id == notification.id);

    if (index >= 0) {
      notifications[index] = notification;
    } else {
      notifications.add(notification);
    }

    await _localDataSource.saveNotifications(notifications);
    return notifications;
  }

  // ============================================
  // MARQUAGE
  // ============================================

  @override
  Future<List<AppNotification>> markAsRead(int notificationId) async {
    final notifications = await getNotifications();
    final index = notifications.indexWhere((n) => n.id == notificationId);

    if (index >= 0) {
      if (notifications[index].isServerNotification) {
        await _api.markAsRead(notificationId);
      }
      notifications[index] = notifications[index].markAsRead();
      await _localDataSource.saveNotifications(notifications);
    }

    return notifications;
  }

  @override
  Future<List<AppNotification>> markAsUnread(int notificationId) async {
    final notifications = await getNotifications();
    final index = notifications.indexWhere((n) => n.id == notificationId);

    if (index >= 0) {
      if (notifications[index].isServerNotification) {
        await _api.markAsUnread(notificationId);
      }
      notifications[index] = notifications[index].markAsUnread();
      await _localDataSource.saveNotifications(notifications);
    }

    return notifications;
  }

  @override
  Future<void> markAllAsRead() async {
    final notifications = await getNotifications();
    if (notifications.any(
      (notification) => notification.isServerNotification,
    )) {
      await _api.markAllAsRead();
    }

    for (int i = 0; i < notifications.length; i++) {
      if (!notifications[i].isRead) {
        notifications[i] = notifications[i].markAsRead();
      }
    }

    await _localDataSource.saveNotifications(notifications);
  }

  @override
  Future<List<AppNotification>> markMultipleAsRead(
    List<int> notificationIds,
  ) async {
    final notifications = await getNotifications();
    for (final notification in notifications) {
      if (notificationIds.contains(notification.id) &&
          notification.isServerNotification) {
        await _api.markAsRead(notification.id);
      }
    }

    for (int i = 0; i < notifications.length; i++) {
      if (notificationIds.contains(notifications[i].id)) {
        notifications[i] = notifications[i].markAsRead();
      }
    }

    await _localDataSource.saveNotifications(notifications);
    return notifications;
  }

  // ============================================
  // ARCHIVAGE
  // ============================================

  @override
  Future<List<AppNotification>> archiveNotification(int notificationId) async {
    final notifications = await getNotifications();
    final index = notifications.indexWhere((n) => n.id == notificationId);

    if (index >= 0) {
      notifications[index] = notifications[index].archive();
      await _localDataSource.saveNotifications(notifications);
    }

    return notifications;
  }

  @override
  Future<List<AppNotification>> unarchiveNotification(
    int notificationId,
  ) async {
    final notifications = await getNotifications();
    final index = notifications.indexWhere((n) => n.id == notificationId);

    if (index >= 0) {
      notifications[index] = notifications[index].unarchive();
      await _localDataSource.saveNotifications(notifications);
    }

    return notifications;
  }

  @override
  Future<void> archiveAllRead() async {
    final notifications = await getNotifications();

    for (int i = 0; i < notifications.length; i++) {
      if (notifications[i].isRead && !notifications[i].isArchived) {
        notifications[i] = notifications[i].archive();
      }
    }

    await _localDataSource.saveNotifications(notifications);
  }

  // ============================================
  // SUPPRESSION
  // ============================================

  @override
  Future<List<AppNotification>> removeNotification(int notificationId) async {
    final notifications = await _localDataSource.getNotifications();
    final index = notifications.indexWhere(
      (entry) => entry.id == notificationId,
    );
    if (index >= 0 && notifications[index].isServerNotification) {
      await _api.remove(notificationId);
    }
    notifications.removeWhere((n) => n.id == notificationId);
    await _localDataSource.saveNotifications(notifications);
    return notifications;
  }

  @override
  Future<List<AppNotification>> removeNotifications(
    List<int> notificationIds,
  ) async {
    final notifications = await _localDataSource.getNotifications();
    for (final notification in notifications) {
      if (notificationIds.contains(notification.id) &&
          notification.isServerNotification) {
        await _api.remove(notification.id);
      }
    }
    notifications.removeWhere((n) => notificationIds.contains(n.id));
    await _localDataSource.saveNotifications(notifications);
    return notifications;
  }

  @override
  Future<void> clearAllNotifications() async {
    await _api.clearAll();
    await _localDataSource.clearNotifications();
  }

  // ============================================
  // SAUVEGARDE
  // ============================================

  @override
  Future<void> saveNotifications(List<AppNotification> notifications) async {
    await _localDataSource.saveNotifications(notifications);
  }

  @override
  Future<List<AppNotification>> syncWithBackend() async {
    final local = await _localDataSource.getNotifications();
    final previousServerById = {
      for (final notification in local)
        if (notification.isServerNotification) notification.id: notification,
    };
    final serverNotifications = (await _api.getNotifications())
        .map((notification) {
          final previous = previousServerById[notification.id];
          return previous == null
              ? notification
              : notification.copyWith(isArchived: previous.isArchived);
        })
        .toList(growable: false);
    final notifications = <AppNotification>[...serverNotifications]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    await _localDataSource.saveNotifications(notifications);
    return notifications;
  }

  @override
  Future<bool> isNotificationsSynced() async {
    return true;
  }

  // ============================================
  // ANNULATION (Undo)
  // ============================================

  @override
  Future<void> saveNotificationsSnapshot() async {
    await _localDataSource.saveNotificationsSnapshot();
  }

  @override
  Future<List<AppNotification>> restoreNotificationsSnapshot() async {
    final snapshot = await _localDataSource.getNotificationsSnapshot();
    if (snapshot == null) return [];

    final current = await _localDataSource.getNotifications();
    final currentServerIds = current
        .where((notification) => notification.isServerNotification)
        .map((notification) => notification.id)
        .toSet();
    for (final notification in snapshot) {
      if (notification.isServerNotification &&
          !currentServerIds.contains(notification.id)) {
        await _api.restore(notification.id);
      }
    }
    return await _localDataSource.restoreNotificationsSnapshot() ?? [];
  }

  @override
  Future<void> clearNotificationsSnapshot() async {
    await _localDataSource.clearNotificationsSnapshot();
  }
}
