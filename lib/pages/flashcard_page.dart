import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/language_api.dart';
import '../services/notification_service.dart';
import '../services/fcm_service.dart';
import '../notifications/notifications_stub.dart';
import '../widgets/custom_appbar.dart';

class FlashcardPage extends StatefulWidget {
  final String? selectedWord;

  const FlashcardPage({super.key, this.selectedWord});

  @override
  State<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends State<FlashcardPage> {
  List<dynamic> cards = [];
  bool isLoading = true;
  int index = 0;
  final FlutterTts tts = FlutterTts();
  String langCode = 'en';
  String uid = '';

  @override
  void initState() {
    super.initState();
    _init();
    _initializeFCM();
    _initializeNotifications();
  }

  @override
  void didUpdateWidget(FlashcardPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 🔥 CORRECTION: Réagir quand le selectedWord change
    if (widget.selectedWord != null && widget.selectedWord != oldWidget.selectedWord) {
      _goToCard(widget.selectedWord!);
    }
  }

  Future<void> _initializeFCM() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      uid = user.uid;
      await FCMService.initializeFCM(uid);
    }
  }

  Future<void> _initializeNotifications() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      uid = user.uid;
      await NotificationService.updateNotificationCount(uid);
    }
  }

  Future<void> _createDailyReminder(String userId) async {
    try {
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      final existingNotification = await FirebaseFirestore.instance
          .collection('notifications')
          .where('userId', isEqualTo: userId)
          .where('type', isEqualTo: 'daily_reminder')
          .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
          .get();

      if (existingNotification.docs.isEmpty) {
        await _createNotification(
          title: '📚 Time to Study!',
          message: 'Don\'t forget to practice your flashcards today!',
          type: 'daily_reminder',
        );

        await FCMService.sendFCMNotification(
          userId: userId,
          title: '📚 Time to Study!',
          body: 'Don\'t forget to practice your flashcards today!',
        );
      }
    } catch (e) {
      print("❌ Erreur rappel quotidien: $e");
    }
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) uid = user.uid;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (userDoc.exists && userDoc.data()?['language'] != null) {
      langCode = userDoc.data()!['language'];
    }

    final fetched = await LanguageApi.getWords(langCode);
    setState(() {
      cards = fetched;
      isLoading = false;
      index = 0;
    });

    // 🔥 CORRECTION: Navigation APRÈS le chargement des cartes
    if (widget.selectedWord != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _goToCard(widget.selectedWord!);
      });
    }
  }

  Future<void> _speak(String text) async {
    await tts.setLanguage("en-US");
    await tts.speak(text);
  }

  void _previousCard() {
    if (cards.isEmpty) return;
    setState(() {
      index = (index - 1) % cards.length;
      if (index < 0) index = cards.length - 1;
    });
  }

  void _nextCard() {
    if (cards.isEmpty) return;
    setState(() {
      index = (index + 1) % cards.length;
    });
  }

  // 🔥 CORRECTION: Méthode améliorée pour trouver la carte
  void _goToCard(String word) {
    if (cards.isEmpty) {
      print("❌ Cartes pas encore chargées pour: $word");
      return;
    }

    final cardIndex = cards.indexWhere((card) =>
    card['word'].toString().toLowerCase() == word.toLowerCase().trim());

    if (cardIndex != -1) {
      setState(() {
        index = cardIndex;
      });
      print("✅ Navigation vers: '$word' (index: $cardIndex)");

      // 🔥 Afficher un message à l'utilisateur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Navigation vers: $word'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      print("❌ Carte non trouvée: '$word'");
      print("📋 Cartes disponibles: ${cards.map((c) => c['word']).toList()}");

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mot "$word" non trouvé dans les cartes'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _createNotification({
    required String title,
    required String message,
    String type = 'info',
    String? word,
  }) async {
    if (uid.isEmpty) {
      print("❌ UID vide - impossible de créer notification");
      return;
    }

    try {
      print("🔄 Création notification: $title");

      final notificationData = {
        'userId': uid,
        'title': title,
        'message': message,
        'type': type,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      };

      if (word != null) {
        notificationData['word'] = word;
      }

      await FirebaseFirestore.instance.collection('notifications').add(notificationData);

      print("✅ Notification créée avec succès: $title");

      await NotificationService.updateNotificationCount(uid);
    } catch (e) {
      print("❌ Erreur création notification: $e");
    }
  }

  Future<void> _markLearned() async {
    if (uid.isEmpty || cards.isEmpty) return;

    final card = cards[index];

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid)
          .collection('learned').doc(card['word']).set({
        'word': card['word'],
        'translation': card['translation'],
        'learnedAt': FieldValue.serverTimestamp()
      });

      await FirebaseFirestore.instance.collection('users').doc(uid)
          .collection('to_review').doc(card['word']).delete();

      await _createNotification(
        title: '🎉 Mot appris !',
        message: 'Félicitations pour : ${card['word']}',
        type: 'success',
        word: card['word'],
      );

      Future.delayed(const Duration(minutes: 2), () async {
        await FCMService.sendFCMNotification(
          userId: uid,
          title: '🎉 Mot appris !',
          body: 'Félicitations pour : ${card['word']}',
        );
      });

      _nextCard();
    } catch (e) {
      print("❌ Erreur marquer comme appris: $e");
    }
  }

  Future<void> _markToReview() async {
    if (uid.isEmpty || cards.isEmpty) return;

    final card = cards[index];

    try {
      await FirebaseFirestore.instance.collection('users').doc(uid)
          .collection('to_review').doc(card['word']).set({
        'word': card['word'],
        'translation': card['translation'],
        'addedAt': FieldValue.serverTimestamp(),
        'nextReview': Timestamp.fromDate(DateTime.now().add(const Duration(minutes: 2))),
        'isLearned': false, // Ajout d'un champ pour suivre l'état d'apprentissage
        'notificationCount': 0, // Compteur de notifications envoyées
      });

      await _createNotification(
        title: '📖 Word to review',
        message: 'Don\'t forget to review: ${card['word']}',
        type: 'review',
        word: card['word'],
      );

      // Démarrer les notifications répétitives
      _startRecurringNotifications(card['word']);

      _nextCard();
    } catch (e) {
      print("❌ Error marking for review: $e");
    }
  }

  Future<void> _startRecurringNotifications(String word) async {
    int notificationCount = 0;
    const maxNotifications = 10; // Limite de sécurité

    // Fonction récursive pour les notifications répétitives
    Future<void> sendRecurringNotification() async {
      try {
        // Vérifier si le mot a été appris
        final reviewDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('to_review')
            .doc(word)
            .get();

        // Si le document n'existe plus ou est marqué comme appris, arrêter
        if (!reviewDoc.exists || reviewDoc['isLearned'] == true) {
          print('✅ Word learned, stopping notifications: $word');
          return;
        }

        // Vérifier la limite de notifications
        if (notificationCount >= maxNotifications) {
          print('⚠️ Maximum notifications reached for: $word');
          return;
        }

        // Attendre 1 minute
        await Future.delayed(const Duration(minutes: 1));

        // Vérifier à nouveau avant d'envoyer
        final updatedDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('to_review')
            .doc(word)
            .get();

        if (!updatedDoc.exists || updatedDoc['isLearned'] == true) {
          return;
        }

        // Envoyer la notification
        await FCMService.sendFCMNotification(
          userId: uid,
          title: '📚 Review Reminder',
          body: 'Time to review: $word',
        );

        await _createNotification(
          title: '📚 Review Reminder',
          message: 'Time to review: $word',
          type: 'reminder',
          word: word,
        );

        // Mettre à jour le compteur
        notificationCount++;
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('to_review')
            .doc(word)
            .update({
          'notificationCount': notificationCount,
          'lastNotification': FieldValue.serverTimestamp(),
        });

        print('🔔 Notification sent for: $word (count: $notificationCount)');

        // Programmer la prochaine notification
        sendRecurringNotification();

      } catch (e) {
        print('❌ Error in recurring notification: $e');
      }
    }

    // Démarrer la première notification après 1 minute
    Future.delayed(const Duration(minutes: 1), () {
      sendRecurringNotification();
    });
  }

// Fonction pour marquer un mot comme appris
  Future<void> _markWordAsLearned(String word) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('to_review')
          .doc(word)
          .update({
        'isLearned': true,
        'learnedAt': FieldValue.serverTimestamp(),
      });

      await _createNotification(
        title: '🎉 Congratulations!',
        message: 'You learned the word: $word',
        type: 'learned',
        word: word,
      );

      print('✅ Word marked as learned: $word');
    } catch (e) {
      print('❌ Error marking word as learned: $e');
    }
  }
  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (cards.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Flashcards')),
        body: const Center(child: Text('Aucune carte disponible')),
      );
    }

    final card = cards[index];

    return Scaffold(
      appBar: const CustomAppBar(title: "Flashcards"),
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          // 🔥 AFFICHER le mot sélectionné pour debug
          if (widget.selectedWord != null)
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.yellow[100],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications, color: Colors.orange, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'Mot sélectionné: ${widget.selectedWord}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[800],
                    ),
                  ),
                ],
              ),
            ),

          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[50],
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${index + 1} / ${cards.length}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: Center(
              child: GestureDetector(
                onTap: () => _speak(card['word']),
                child: Card(
                  margin: const EdgeInsets.all(20),
                  elevation: 8,
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          card['word'],
                          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          card['translation'].toString(),
                          style: const TextStyle(fontSize: 20, color: Colors.grey),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ElevatedButton(
                  onPressed: _previousCard,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_ios, size: 16),
                      SizedBox(width: 4),
                      Text('Previous', style: TextStyle(fontSize: 14)),
                    ],
                  ),
                ),

                ElevatedButton(
                  onPressed: _nextCard,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Next', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _markToReview,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  ),
                  child: const Text('À réviser', style: TextStyle(fontSize: 16)),
                ),
                ElevatedButton(
                  onPressed: _markLearned,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  ),
                  child: const Text('Appris', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}