class LogeFacileAdminDashboard {
  final int totalUsers;
  final int totalOwners;
  final int totalTenants;
  final int totalListings;
  final int publishedListings;
  final int availableListings;
  final int rentedListings;
  final int removedListings;

  const LogeFacileAdminDashboard({
    required this.totalUsers,
    required this.totalOwners,
    required this.totalTenants,
    required this.totalListings,
    required this.publishedListings,
    required this.availableListings,
    required this.rentedListings,
    required this.removedListings,
  });

  factory LogeFacileAdminDashboard.fromJson(Map<String, dynamic> json) {
    final statistics = Map<String, dynamic>.from(json['statistics'] as Map);
    return LogeFacileAdminDashboard(
      totalUsers: (statistics['total_utilisateurs'] as num? ?? 0).toInt(),
      totalOwners: (statistics['total_proprietaires'] as num? ?? 0).toInt(),
      totalTenants: (statistics['total_locataires'] as num? ?? 0).toInt(),
      totalListings: (statistics['total_annonces'] as num? ?? 0).toInt(),
      publishedListings: (statistics['annonces_publiees'] as num? ?? 0).toInt(),
      availableListings: (statistics['logements_disponibles'] as num? ?? 0)
          .toInt(),
      rentedListings: (statistics['logements_loues'] as num? ?? 0).toInt(),
      removedListings: (statistics['annonces_retirees'] as num? ?? 0).toInt(),
    );
  }
}

class AdminUserSummary {
  final int id;
  final String name;
  final String email;
  final String accountStatus;
  final List<String> roles;

  const AdminUserSummary({
    required this.id,
    required this.name,
    required this.email,
    required this.accountStatus,
    required this.roles,
  });

  factory AdminUserSummary.fromJson(Map<String, dynamic> json) {
    final roles = (json['roles'] as List<dynamic>? ?? [])
        .map((role) {
          if (role is Map) return role['name']?.toString() ?? '';
          return role.toString();
        })
        .where((role) => role.isNotEmpty)
        .toList();

    return AdminUserSummary(
      id: (json['id'] as num).toInt(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      accountStatus: json['account_status']?.toString() ?? 'active',
      roles: roles,
    );
  }

  bool get isActive => accountStatus == 'active';
}

class AdminListingSummary {
  final int id;
  final String title;
  final String neighborhood;
  final double monthlyRent;
  final String currency;
  final int bedrooms;
  final String status;
  final String moderationStatus;
  final String? moderationReason;
  final String? ownerName;

  const AdminListingSummary({
    required this.id,
    required this.title,
    required this.neighborhood,
    required this.monthlyRent,
    required this.currency,
    required this.bedrooms,
    required this.status,
    required this.moderationStatus,
    this.moderationReason,
    this.ownerName,
  });

  factory AdminListingSummary.fromJson(Map<String, dynamic> json) {
    final owner = json['proprietaire'];
    return AdminListingSummary(
      id: (json['id'] as num).toInt(),
      title: json['title']?.toString() ?? '',
      neighborhood: json['neighborhood']?.toString() ?? '',
      monthlyRent: (json['monthly_rent'] as num? ?? 0).toDouble(),
      currency: json['currency']?.toString() ?? 'USD',
      bedrooms: (json['bedrooms'] as num? ?? 0).toInt(),
      status: json['status']?.toString() ?? 'draft',
      moderationStatus: json['moderation_status']?.toString() ?? 'normal',
      moderationReason: json['moderation_reason']?.toString(),
      ownerName: owner is Map ? owner['nom']?.toString() : null,
    );
  }
}
