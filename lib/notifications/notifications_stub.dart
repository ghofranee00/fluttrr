// notifications_stub.dart
// Import conditionnel selon la plateforme
export 'notifications_mobile.dart'
if (dart.library.html) 'notifications_web.dart';