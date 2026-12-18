class UserPreferences {
  const UserPreferences({
    this.themeMode = 'system',
    this.locale = 'fr',
    this.listingUpdates = true,
    this.favoriteAvailability = true,
    this.visitRequests = true,
    this.visitUpdates = true,
    this.platformAnnouncements = true,
    this.messages = true,
  });

  final String themeMode;
  final String locale;
  final bool listingUpdates;
  final bool favoriteAvailability;
  final bool visitRequests;
  final bool visitUpdates;
  final bool platformAnnouncements;
  final bool messages;

  UserPreferences copyWith({
    String? themeMode,
    String? locale,
    bool? listingUpdates,
    bool? favoriteAvailability,
    bool? visitRequests,
    bool? visitUpdates,
    bool? platformAnnouncements,
    bool? messages,
  }) {
    return UserPreferences(
      themeMode: themeMode ?? this.themeMode,
      locale: locale ?? this.locale,
      listingUpdates: listingUpdates ?? this.listingUpdates,
      favoriteAvailability: favoriteAvailability ?? this.favoriteAvailability,
      visitRequests: visitRequests ?? this.visitRequests,
      visitUpdates: visitUpdates ?? this.visitUpdates,
      platformAnnouncements:
          platformAnnouncements ?? this.platformAnnouncements,
      messages: messages ?? this.messages,
    );
  }

  Map<String, dynamic> toJson() => {
    'theme_mode': themeMode,
    'locale': locale,
    'notifications': {
      'listing_updates': listingUpdates,
      'favorite_availability': favoriteAvailability,
      'visit_requests': visitRequests,
      'visit_updates': visitUpdates,
      'platform_announcements': platformAnnouncements,
      'messages': messages,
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
      'listing_updates',
      'favorite_availability',
      'visit_requests',
      'visit_updates',
      'platform_announcements',
      'messages',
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
      listingUpdates: notificationEnabled('listing_updates'),
      favoriteAvailability: notificationEnabled('favorite_availability'),
      visitRequests: notificationEnabled('visit_requests'),
      visitUpdates: notificationEnabled('visit_updates'),
      platformAnnouncements: notificationEnabled('platform_announcements'),
      messages: notificationEnabled('messages'),
    );
  }
}
