import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:word_master/pages/chatbot_page.dart';
import 'package:word_master/services/notification_service.dart';
import 'firebase_options.dart';

// Pages
import 'pages/welcome_page.dart';
import 'pages/register_page.dart';
import 'pages/login_page.dart';
import 'pages/learn_page.dart';
import 'pages/flashcard_page.dart';
import 'pages/choose_language_page.dart';
import 'pages/profile_page.dart';
import 'pages/quiz_page.dart';
import 'pages/leaderboard_page.dart';
//import 'package:flutter_dotenv/flutter_dotenv.dart';

// Widgets
import 'widgets/quizzes_widget.dart';
import 'widgets/tools_widget.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
//  await NotificationService.initialize();

  //await NotificationService.requestPermissions();
 // await dotenv.load(fileName: ".env");

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,


      home: FirebaseAuth.instance.currentUser != null
          ? const HomeNav()
          : const WelcomePage(),

      routes: {
        '/profile': (context) => const ProfilePage(),
        '/welcome': (context) => const WelcomePage(),
        '/register': (context) => const RegisterPage(),
        '/login': (context) => const LoginPage(),
        '/learn': (context) => const LearnPage(),
        '/flashcards': (context) => const FlashcardPage(),
        '/choose-language': (context) => ChooseLanguagePage(),
        '/leaderboard': (context) => const LeaderboardPage(),
        '/quiz': (context) => const QuizPage(difficulty: "easy"),
        '/home': (context) => const HomeNav(),
        '/ChatBot': (context) => ChatbotPage(),
      });
  }
}


class HomeNav extends StatefulWidget {
  const HomeNav({super.key});

  @override
  State<HomeNav> createState() => _HomeNavState();
}

class _HomeNavState extends State<HomeNav> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    ProfilePage(),
    QuizzesWidget(),
    ToolsWidget(),
    ChatbotPage(),
  ];


  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.quiz), label: 'Quizzes'),
          BottomNavigationBarItem(icon: Icon(Icons.build), label: 'Tools'),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: "Chatbot",
          )

          // BottomNavigationBarItem(icon: Icon(Icons.build), label: 'ChooseLanguagePage'),
        ],
      ),
    );
  }
}
