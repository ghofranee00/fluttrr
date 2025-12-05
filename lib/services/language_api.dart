import 'dart:convert';
import 'package:http/http.dart' as http;

class LanguageApi {

  static const String baseUrl =
      "https://ranimaziza.github.io/wordmaster-api";

  static Future<List<dynamic>> getWords(String langCode) async {
    final url = Uri.parse("$baseUrl/$langCode.json");

    final response = await http.get(url);

    if (response.statusCode == 200) {
      try {
        return json.decode(response.body) as List<dynamic>;
      } catch (_) {
        throw Exception("Erreur format JSON");
      }
    } else {
      throw Exception("Erreur HTTP ${response.statusCode}");
    }
  }
}
