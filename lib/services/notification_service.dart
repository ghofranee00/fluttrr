import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  static int _notificationCount = 0;
  static final ValueNotifier<int> notificationCountNotifier = ValueNotifier(0);


  static Future<void> updateNotificationCount(String userId) async {
    try {
      if (userId.isEmpty) {
        print(" UserID vide - impossible de mettre à jour le badge");
        return;
      }

      print(" Mise à jour du badge pour l'utilisateur: $userId");

      final unreadNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      _notificationCount = unreadNotifications.docs.length;
      notificationCountNotifier.value = _notificationCount;

      print("📢 Badge mis à jour: $_notificationCount notifications non lues pour user: $userId");

    } catch (e) {
      print("❌ Erreur mise à jour badge: $e");
    }
  }

  // 🔔 Marquer une notification comme lue
  static Future<void> markAsRead(String notificationId, String userId) async {
    try {
      if (notificationId.isEmpty || userId.isEmpty) {
        print("❌ ID notification ou UserID vide");
        return;
      }

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});

      await updateNotificationCount(userId);
      print("✅ Notification $notificationId marquée comme lue");
    } catch (e) {
      print("❌ Erreur marquer comme lu: $e");
    }
  }

  // 🔔 Marquer toutes les notifications comme lues
  static Future<void> markAllAsRead(String userId) async {
    try {
      if (userId.isEmpty) {
        print("❌ UserID vide");
        return;
      }

      final unreadNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      if (unreadNotifications.docs.isEmpty) {
        print("ℹ️ Aucune notification non lue à marquer");
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (final doc in unreadNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
      await updateNotificationCount(userId);
      print("✅ ${unreadNotifications.docs.length} notification(s) marquée(s) comme lue(s)");
    } catch (e) {
      print("❌ Erreur marquer tout comme lu: $e");
    }
  }

  // 🔔 Supprimer une notification
  static Future<void> deleteNotification(String notificationId, String userId) async {
    try {
      if (notificationId.isEmpty || userId.isEmpty) {
        print("❌ ID notification ou UserID vide");
        return;
      }

      await FirebaseFirestore.instance
          .collection('notifications')
          .doc(notificationId)
          .delete();

      await updateNotificationCount(userId);
      print("🗑️ Notification $notificationId supprimée");
    } catch (e) {
      print("❌ Erreur suppression notification: $e");
    }
  }

  // 🔔 Supprimer toutes les notifications lues
  static Future<void> deleteAllReadNotifications(String userId) async {
    try {
      if (userId.isEmpty) {
        print("❌ UserID vide");
        return;
      }

      final readNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: true)
          .get();

      if (readNotifications.docs.isEmpty) {
        print("ℹ️ Aucune notification lue à supprimer");
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (final doc in readNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print("🗑️ ${readNotifications.docs.length} notification(s) lue(s) supprimée(s)");
    } catch (e) {
      print("❌ Erreur suppression notifications lues: $e");
    }
  }

  // 🔔 Créer une notification
  static Future<void> createNotification({
    required String userId,
    required String title,
    required String message,
    String type = 'info',
  }) async {
    try {
      if (userId.isEmpty) {
        print("❌ UserID vide - impossible de créer notification");
        return;
      }

      print("🔄 Création notification: $title");

      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print("✅ Notification créée avec succès: $title");

      // Mettre à jour le badge
      await updateNotificationCount(userId);
    } catch (e) {
      print("❌ Erreur création notification: $e");
    }
  }

  // 🔔 Widget badge pour AppBar
  static Widget notificationBadge(Widget icon, String userId) {
    if (userId.isEmpty) {
      return icon;
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .snapshots(),
      builder: (context, snapshot) {
        // Gestion des erreurs
        if (snapshot.hasError) {
          print("❌ Erreur stream badge: ${snapshot.error}");
          return icon;
        }

        // En cours de chargement
        if (snapshot.connectionState == ConnectionState.waiting) {
          return icon;
        }

        // Pas de données
        if (!snapshot.hasData) {
          return icon;
        }

        final count = snapshot.data!.docs.length;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            icon,
            if (count > 0)
              Positioned(
                right: -5,
                top: -5,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 20,
                    minHeight: 20,
                  ),
                  child: Text(
                    count > 9 ? '9+' : count.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
          ],
        );
      },
    );
  }

  // 🔔 Récupérer le nombre de notifications non lues (Stream)
  static Stream<int> getNotificationCountStream(String userId) {
    if (userId.isEmpty) {
      return Stream.value(0);
    }

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length)
        .handleError((error) {
      print("❌ Erreur stream compteur: $error");
      return 0;
    });
  }

  // 🔔 Récupérer les notifications (Stream)
  static Stream<List<Map<String, dynamic>>> getNotificationsStream(String userId) {
    if (userId.isEmpty) {
      return Stream.value([]);
    }

    return FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
      final data = doc.data();
      return {
        'id': doc.id,
        'title': data['title'] ?? '',
        'message': data['message'] ?? '',
        'type': data['type'] ?? 'info',
        'isRead': data['isRead'] ?? false,
        'createdAt': data['createdAt'] != null
            ? (data['createdAt'] as Timestamp).toDate()
            : DateTime.now(),
      };
    }).toList())
        .handleError((error) {
      print("❌ Erreur stream notifications: $error");
      return [];
    });
  }

  // 🔔 Récupérer le compteur actuel
  static int getCurrentNotificationCount() {
    return _notificationCount;
  }

  // 🔔 Vérifier s'il y a des notifications non lues
  static Future<bool> hasUnreadNotifications(String userId) async {
    try {
      if (userId.isEmpty) return false;

      final unreadNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('isRead', isEqualTo: false)
          .get();

      return unreadNotifications.docs.isNotEmpty;
    } catch (e) {
      print("❌ Erreur vérification notifications non lues: $e");
      return false;
    }
  }

  // 🔔 Obtenir les statistiques des notifications
  static Future<Map<String, int>> getNotificationStats(String userId) async {
    try {
      if (userId.isEmpty) {
        return {'total': 0, 'unread': 0, 'read': 0};
      }

      final allNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .get();

      final total = allNotifications.docs.length;
      final unread = allNotifications.docs
          .where((doc) => (doc.data()['isRead'] ?? false) == false)
          .length;
      final read = total - unread;

      return {
        'total': total,
        'unread': unread,
        'read': read,
      };
    } catch (e) {
      print("❌ Erreur statistiques notifications: $e");
      return {'total': 0, 'unread': 0, 'read': 0};
    }
  }

  // 🔔 Nettoyer les anciennes notifications (plus de 30 jours)
  static Future<void> cleanupOldNotifications(String userId) async {
    try {
      if (userId.isEmpty) return;

      final thirtyDaysAgo = DateTime.now().subtract(const Duration(days: 30));

      final oldNotifications = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('createdAt', isLessThan: Timestamp.fromDate(thirtyDaysAgo))
          .get();

      if (oldNotifications.docs.isEmpty) {
        print("ℹ️ Aucune ancienne notification à nettoyer");
        return;
      }

      final batch = FirebaseFirestore.instance.batch();

      for (final doc in oldNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
      print("🧹 ${oldNotifications.docs.length} ancienne(s) notification(s) nettoyée(s)");
    } catch (e) {
      print("❌ Erreur nettoyage notifications: $e");
    }
  }
}