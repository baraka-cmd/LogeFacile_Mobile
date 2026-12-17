class UserPreferences {
  const UserPreferences({
    this.themeMode = 'system',
    this.locale = 'fr',
    this.allNotifications = true,
    this.visitUpdates = true,
    this.listingUpdates = true,
    this.reviewUpdates = true,
    this.favoriteAvailability = true,
    this.platformAnnouncements = true,
  });

  final String themeMode;
  final String locale;
  final bool allNotifications;
  final bool visitUpdates;
  final bool listingUpdates;
  final bool reviewUpdates;
  final bool favoriteAvailability;
  final bool platformAnnouncements;

  UserPreferences copyWith({
    String? themeMode,
    String? locale,
    bool? allNotifications,
    bool? visitUpdates,
    bool? listingUpdates,
    bool? reviewUpdates,
    bool? favoriteAvailability,
    bool? platformAnnouncements,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      allNotifications: allNotifications ?? this.allNotifications,
      visitUpdates: visitUpdates ?? this.visitUpdates,
      listingUpdates: listingUpdates ?? this.listingUpdates,
      reviewUpdates: reviewUpdates ?? this.reviewUpdates,
      favoriteAvailability: favoriteAvailability ?? this.favoriteAvailability,
      platformAnnouncements:
          platformAnnouncements ?? this.platformAnnouncements,
    );
  }

  Map<String, dynamic> toJson() => {
    'theme_mode': themeMode,
    'locale': locale,
    'notifications': {
      'all_notifications': allNotifications,
      'visit_updates': visitUpdates,
      'listing_updates': listingUpdates,
      'review_updates': reviewUpdates,
      'favorite_availability': favoriteAvailability,
      'platform_announcements': platformAnnouncements,
    },
  };

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    const supportedModes = {'system', 'light', 'dark'};
    final mode = json['theme_mode'];
    if (mode != null && (mode is! String || !supportedModes.contains(mode))) {
      throw const FormatException('Mode de thème invalide.');
    }

    final locale = json['locale'];
    if (locale != null && locale != 'fr') {
      throw const FormatException('Langue de préférences non prise en charge.');
    }

    final notifications = json['notifications'];
    if (notifications != null && notifications is! Map) {
      throw const FormatException('Préférences de notifications invalides.');
    }
    final notificationMap = notifications == null
        ? const <String, dynamic>{}
        : Map<String, dynamic>.from(notifications as Map);
    const supportedNotificationKeys = {
      'all_notifications',
      'visit_updates',
      'listing_updates',
      'review_updates',
      'favorite_availability',
      'platform_announcements',
    };
    if (notificationMap.keys.any(
      (key) => !supportedNotificationKeys.contains(key),
    )) {
      throw const FormatException('Type de notification non pris en charge.');
    }

    bool notificationEnabled(String key) {
      final value = notificationMap[key];
      if (value == null) return true;
      if (value is! bool) {
        throw FormatException('Préférence de notification invalide : $key.');
      }
      return value;
    }

    return UserPreferences(
      themeMode: mode as String? ?? 'system',
      locale: locale as String? ?? 'fr',
      allNotifications: notificationEnabled('all_notifications'),
      visitUpdates: notificationEnabled('visit_updates'),
      listingUpdates: notificationEnabled('listing_updates'),
      reviewUpdates: notificationEnabled('review_updates'),
      favoriteAvailability: notificationEnabled('favorite_availability'),
      platformAnnouncements: notificationEnabled('platform_announcements'),
    );
  }
}
