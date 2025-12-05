import 'package:flutter/material.dart';
import '../pages/quiz_page.dart';
import '../widgets/custom_appbar.dart';

class QuizzesWidget extends StatelessWidget {
  const QuizzesWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const CustomAppBar(title: "Quizzes"),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () => Navigator.pushNamed(context, '/quiz'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
              child: const Text("Quiz Easy"),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QuizPage(difficulty: "medium")),
              ),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
              child: const Text("Quiz Medium"),
            ),
          ],
        ),
      ),
    );
  }
}
