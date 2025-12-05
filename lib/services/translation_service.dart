import 'dart:convert';
import 'package:http/http.dart' as http;

class TranslationService {
  static const String apiUrl = "https://libretranslate.de/detect";

  Future<String> detectLanguage(String text) async {
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"q": text}),
      );

      final data = jsonDecode(response.body);

      // Langue détectée (ex: "en" , "fr", "ar")
      final detected = data[0]["language"];

      // ⚠️ MyMemory NE SUPPORTE PAS "auto"
      // Donc si le détecteur renvoie auto → on met EN par défaut
      if (detected == "auto" || detected == "") {
        return "en";
      }

      return detected;
    } catch (e) {
      return "en"; // fallback en cas d’erreur
    }
  }
}
