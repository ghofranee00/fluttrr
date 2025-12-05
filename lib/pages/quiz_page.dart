// lib/pages/quiz_page.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/language_api.dart';
import 'package:uuid/uuid.dart';

import '../widgets/custom_appbar.dart';

class QuizPage extends StatefulWidget {
  final String difficulty; // "easy","medium","hard"
  const QuizPage({super.key, this.difficulty = "easy"});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  List<dynamic> words = [];
  bool isLoading = true;
  int currentIndex = 0;
  int score = 0;
  int totalQuestions = 10;
  List<String> choices = [];
  String langCode = 'en';

  @override
  void initState() {
    super.initState();
    _loadWordsAndStart();
  }

  Future<void> _loadWordsAndStart() async {
    setState(() => isLoading = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && doc.data()?['language'] != null) {
        langCode = doc.data()!['language'];
      }
    }

    final fetched = await LanguageApi.getWords(langCode);
    setState(() {
      words = fetched;
      isLoading = false;
      totalQuestions = min(10, words.length);
    });
    _prepareQuestion();
  }

  void _prepareQuestion() {
    if (words.isEmpty) return;

    final rnd = Random();
    final current = words[rnd.nextInt(words.length)];

    final correct = current['translation'].toString();
    final otherTranslations =
    words.map((w) => w['translation'].toString()).toList();

    otherTranslations.remove(correct);
    otherTranslations.shuffle();

    final List<String> opts = [correct];
    opts.addAll(otherTranslations.take(3));
    opts.shuffle();

    setState(() {
      choices = opts;
      _currentWord = current;
    });
  }

  late Map<String, dynamic> _currentWord;

  int _pointsForDifficulty() {
    switch (widget.difficulty) {
      case "medium":
        return 20;
      case "hard":
        return 30;
      default:
        return 10;
    }
  }

  void _answer(String selected) {
    final correct = _currentWord['translation'].toString();
    final pts = _pointsForDifficulty();

    if (selected == correct) {
      score += pts;
    }

    if (currentIndex + 1 >= totalQuestions) {
      _finishQuiz();
    } else {
      setState(() {
        currentIndex += 1;
      });
      _prepareQuestion();
    }
  }

  Future<void> _finishQuiz() async {
    setState(() => isLoading = true);

    final user = FirebaseAuth.instance.currentUser;
    final uid = user!.uid;

    final attemptId = const Uuid().v4();
    final maxScore = totalQuestions * _pointsForDifficulty();

    // save attempt
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('quiz_attempts')
        .doc(attemptId)
        .set({
      'score': score,
      'maxScore': maxScore,
      'difficulty': widget.difficulty,
      'total': totalQuestions,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // 🔥 Transaction sécurisée pour mettre à jour les points
    final userRef =
    FirebaseFirestore.instance.collection('users').doc(uid);

    await FirebaseFirestore.instance.runTransaction((tx) async {
      final snap = await tx.get(userRef);

      int existing = 0;

      if (snap.exists && (snap.data() ?? {}).containsKey('points')) {
        final val = snap.data()!['points'];

        if (val is int) {
          existing = val;
        } else if (val is double) {
          existing = val.toInt();
        } else {
          existing = 0;
        }
      }

      tx.update(userRef, {'points': existing + score});
    });

    setState(() => isLoading = false);

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Quiz terminé"),
        content: Text("Ton score : $score / $maxScore"),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop();
            },
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }
    if (words.isEmpty) {
      return Scaffold(
          body: Center(child: Text("Aucun mot disponible pour le quiz")));
    }

    return Scaffold(
      appBar: const CustomAppBar(title: "Quize"),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            LinearProgressIndicator(
                value: (currentIndex + 1) / totalQuestions),
            const SizedBox(height: 12),
            Text(
              "Question ${currentIndex + 1} / $totalQuestions",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  _currentWord['word'].toString(),
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ...choices.map(
                  (c) => Container(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black,
                  ),
                  onPressed: () => _answer(c),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      c,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            Text("Score actuel: $score",
                style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
