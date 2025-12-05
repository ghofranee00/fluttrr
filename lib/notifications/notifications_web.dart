// notifications_web.dart
import 'dart:html' as html;

void showNotification(String title, String message) {
  print("📢 Notification web: $title - $message");

  // Les notifications FCM sont gérées automatiquement par le service worker
  // Cette fonction est maintenant principalement pour le logging
  _logNotification(title, message);
}

void _logNotification(String title, String message) {
  print('🔔 [$title]: $message');

  // Optionnel: afficher une notification native si FCM n'est pas disponible
  if (html.Notification.supported ?? false) {
    html.Notification.requestPermission().then((permission) {
      if (permission == 'granted') {
        final notification = html.Notification(
            title,
            body: message,
            icon: '/icons/Icon-192.png'
        );

        Future.delayed(const Duration(seconds: 5), () {
          notification.close();
        });
      }
    });
  }
}