import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../pages/logout.dart';
import '../pages/notifications_page.dart';
import '../services/notification_service.dart'; // Import du service

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  const CustomAppBar({super.key, required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

    return AppBar(
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: Colors.green,
      centerTitle: true,
      iconTheme: const IconThemeData(color: Colors.white),
      actions: [
        // 🔔 Icône Notification avec badge - AVEC NOTIFICATIONSERVICE
        NotificationService.notificationBadge(
          IconButton(
            onPressed: () => _navigateToNotifications(context, uid),
            icon: const Icon(Icons.notifications_none),
            tooltip: 'Notifications',
          ),
          uid,
        ),

        // 🔐 Icône Logout
        IconButton(
          onPressed: () => AuthUtils.logout(context),
          icon: const Icon(Icons.logout),
        ),
      ],
    );
  }

  // 🔔 Navigation vers la page des notifications
  void _navigateToNotifications(BuildContext context, String uid) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationsPage(uid: uid),
      ),
    );
  }
}
