import 'package:flutter/material.dart';

import 'admin_sidebar.dart';

/// Compatibilité de l'ancien point d'entrée Drawer.
/// Le rendu est désormais partagé avec la sidebar responsive LogeFacile.
class AdminDrawer extends StatelessWidget {
  const AdminDrawer({
    super.key,
    required this.currentRoute,
    this.adminName = 'Administration LogeFacile',
    this.adminEmail = '',
    this.adminAvatar,
    this.onNavigate,
    this.onLogout,
  });

  final String currentRoute;
  final String adminName;
  final String adminEmail;
  final String? adminAvatar;
  final ValueChanged<String>? onNavigate;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: MediaQuery.sizeOf(context).width < 360
          ? MediaQuery.sizeOf(context).width * 0.88
          : 304,
      child: SafeArea(
        child: AdminSidebar(
          currentRoute: currentRoute,
          adminName: adminName,
          adminEmail: adminEmail,
          adminAvatar: adminAvatar,
          onNavigate: onNavigate,
          onLogout: onLogout,
        ),
      ),
    );
  }
}
