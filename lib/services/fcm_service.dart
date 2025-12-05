// services/fcm_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FCMService {

  // 🔹 Initialiser FCM et sauvegarder le token
  static Future<void> initializeFCM(String userId) async {
    try {
      print('🔄 Initialisation FCM pour user: $userId');

      // Le token est automatiquement géré par le JavaScript dans index.html
      // On attend un peu que le token soit généré
      await Future.delayed(const Duration(seconds: 3));

      print('✅ FCM initialisé pour user: $userId');
    } catch (e) {
      print('❌ Erreur initialisation FCM: $e');
    }
  }

  // 🔹 Envoyer une notification FCM via Cloud Functions ou directement
  static Future<void> sendFCMNotification({
    required String userId,
    required String title,
    required String body,
    String type = 'info',
  }) async {
    try {
      print('🔄 Envoi notification FCM: $title');

      // Méthode 1: Via Firestore trigger (recommandé)
      await _sendViaFirestoreTrigger(userId, title, body, type);

      // Méthode 2: Directement via HTTP (nécessite un serveur)
      // await _sendViaHTTP(userId, title, body);

      print('✅ Notification FCM envoyée: $title');
    } catch (e) {
      print('❌ Erreur envoi FCM: $e');
    }
  }

  // 🔹 Méthode 1: Envoyer via trigger Firestore
  static Future<void> _sendViaFirestoreTrigger(
      String userId, String title, String body, String type) async {

    // Créer un document dans une collection dédiée aux notifications FCM
    await FirebaseFirestore.instance.collection('fcm_notifications').add({
      'userId': userId,
      'title': title,
      'body': body,
      'type': type,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // 🔹 Méthode 2: Envoyer directement via HTTP (avancé)
  static Future<void> _sendViaHTTP(String userId, String title, String body) async {
    // Cette méthode nécessite un serveur backend
    // Pour l'instant on utilise la méthode Firestore
  }

  // 🔹 Envoyer une notification de test
  static Future<void> sendTestNotification(String userId) async {
    if (userId.isEmpty) return;

    try {
      await sendFCMNotification(
        userId: userId,
        title: '🧪 Test FCM',
        body: 'Cette notification utilise Firebase Cloud Messaging!',
        type: 'test',
      );

      // Créer aussi une notification locale
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'title': '🧪 Test FCM',
        'message': 'Notification FCM test envoyée avec succès!',
        'type': 'test',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Test FCM terminé');
    } catch (e) {
      print('❌ Erreur test FCM: $e');
    }
  }

  // 🔹 Programmer une notification FCM pour plus tard
  static Future<void> scheduleFCMNotification({
    required String userId,
    required String title,
    required String body,
    required Duration delay,
  }) async {
    try {
      // Programmer l'envoi via Firestore
      final scheduledTime = DateTime.now().add(delay);

      await FirebaseFirestore.instance.collection('scheduled_notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'scheduledFor': Timestamp.fromDate(scheduledTime),
        'status': 'scheduled',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Notification FCM programmée pour ${delay.inSeconds} secondes');
    } catch (e) {
      print('❌ Erreur programmation FCM: $e');
    }
  }

  // 🔹 Récupérer les tokens FCM des utilisateurs (pour admin)
  static Future<List<String>> getUserFCMTokens(String userId) async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (userDoc.exists && userDoc.data()?['fcmTokens'] != null) {
        final tokens = List<String>.from(userDoc.data()!['fcmTokens'] ?? []);
        return tokens;
      }

      return [];
    } catch (e) {
      print('❌ Erreur récupération tokens FCM: $e');
      return [];
    }
  }
}