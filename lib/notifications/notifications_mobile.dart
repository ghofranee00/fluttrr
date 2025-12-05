// notifications_mobile.dart
import 'package:flutter/material.dart';

void showNotification(String title, String message) {
  // Ici on ne peut pas utiliser dart:html, donc on utilise juste print
  // ou tu peux afficher un Snackbar directement via BuildContext si disponible
  print("Notification Mobile: $title - $message");
}
