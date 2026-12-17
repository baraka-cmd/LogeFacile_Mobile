class ProfileSummary {
  const ProfileSummary({
    required this.role,
    this.visitsTotal = 0,
    this.visitsPending = 0,
    this.favoritesTotal = 0,
    this.listingsTotal = 0,
    this.visitsReceived = 0,
    this.reviewsReceived = 0,
    this.notificationsUnread = 0,
  });

  final String role;
  final int visitsTotal;
  final int visitsPending;
  final int favoritesTotal;
  final int listingsTotal;
  final int visitsReceived;
  final int reviewsReceived;
  final int notificationsUnread;

  bool get isOwner => role == 'owner';
  bool get isTenant => role == 'tenant';
}
