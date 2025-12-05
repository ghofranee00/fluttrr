import 'package:flutter/material.dart';
import '../services/chatbot_service.dart';

class ChatbotPage extends StatefulWidget {
  @override
  _ChatbotPageState createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final TextEditingController _controller = TextEditingController();
  List<Map<String, String>> messages = [];
  String selectedLang = "fr";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("AI Chatbot"),
        backgroundColor: Colors.green,
      ),
      body: Column(
        children: [
          DropdownButton<String>(
            value: selectedLang,
            items: const [
              DropdownMenuItem(value: "fr", child: Text("Français")),
              DropdownMenuItem(value: "en", child: Text("English")),
              DropdownMenuItem(value: "ar", child: Text("العربية")),
              DropdownMenuItem(value: "es", child: Text("Español")),
            ],
            onChanged: (value) {
              setState(() => selectedLang = value!);
            },
          ),

          Expanded(
            child: ListView.builder(
              itemCount: messages.length,
              itemBuilder: (context, index) {
                return Align(
                  alignment: messages[index]["from"] == "user"
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    margin: EdgeInsets.all(10),
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(messages[index]["text"]!),
                  ),
                );
              },
            ),
          ),

          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: "Écrire...",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.send, color: Colors.green),
                onPressed: () async {
                  final text = _controller.text.trim();
                  if (text.isEmpty) return;

                  setState(() {
                    messages.add({"from": "user", "text": text});
                  });

                  _controller.clear();

                  final reply =
                  await ChatbotService.processMessage(text, selectedLang);

                  setState(() {
                    messages.add({"from": "bot", "text":
                    "Traduction : ${reply["translated"]}\n"
                        "Suggestion : ${reply["suggestion"]}"
                    });
                  });
                },
              )
            ],
          ),
        ],
      ),
    );
  }
}
