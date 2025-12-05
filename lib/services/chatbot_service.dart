import 'dart:convert';
import 'package:http/http.dart' as http;
import '../services/translation_service.dart';

class ChatbotService {
  static const String apiUrl = "https://api.mymemory.translated.net/get";
  static final TranslationService _translationService = TranslationService();

  static Future<Map<String, String>> processMessage(
      String text, String targetLang) async {
    try {
      // 1️⃣ Détecter la langue du texte
      final sourceLang = await _translationService.detectLanguage(text);

      // 2️⃣ Correction si source == cible → pivot EN
      String finalSource = sourceLang;
      if (sourceLang == targetLang) {
        finalSource = "en";
      }

      print("Langue détectée : $sourceLang  | Langue utilisée : $finalSource");

      // 3️⃣ Appel API
      final url =
      Uri.parse("$apiUrl?q=$text&langpair=$finalSource|$targetLang");

      final response = await http.get(url);
      final data = jsonDecode(response.body);

      final translated = data["responseData"]["translatedText"] ?? "";

      return {
        "original": text,
        "translated": translated,
        "suggestion": _generateSuggestion(text, translated),
      };
    } catch (e) {
      return {
        "original": text,
        "translated": "Erreur de traduction",
        "suggestion": "",
      };
    }
  }

  static String _generateSuggestion(String original, String translated) {
    if (translated.toLowerCase() == original.toLowerCase()) {
      return "Phrase correcte 👍";
    }
    return "Suggestion : $translated";
  }
}
