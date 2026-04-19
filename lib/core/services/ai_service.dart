import 'dart:convert';
import 'package:http/http.dart' as http;

class AIService {
  static const String _baseUrl =
      "https://api.openai.com/v1/chat/completions";

  /// 🔐 Use --dart-define=OPENAI_API_KEY=your_key
  static const String _apiKey =
  String.fromEnvironment('OPENAI_API_KEY');

  /// 🔥 COMMON REQUEST METHOD (REUSABLE)
  static Future<String> _sendRequest(String prompt) async {
    if (_apiKey.isEmpty) {
      return "API key missing. Use --dart-define=OPENAI_API_KEY=...";
    }

    try {
      final response = await http
          .post(
        Uri.parse(_baseUrl),
        headers: {
          "Authorization": "Bearer $_apiKey",
          "Content-Type": "application/json",
        },
        body: jsonEncode({
          "model": "gpt-4.1-mini", // ✅ FIXED MODEL
          "messages": [
            {
              "role": "system",
              "content":
              "You are a helpful assistant for reading and learning."
            },
            {
              "role": "user",
              "content": prompt,
            }
          ],
          "temperature": 0.7,
        }),
      )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        return "Error ${response.statusCode}: ${response.body}";
      }

      final data = jsonDecode(response.body);

      /// ✅ SAFER PARSING (FIXED)
      final content = data['choices'] != null &&
          data['choices'].isNotEmpty &&
          data['choices'][0]['message'] != null
          ? data['choices'][0]['message']['content']
          : null;

      if (content == null) {
        return "No response from AI.";
      }

      return content.toString().trim();
    } catch (e) {
      return "Network error. Try again.";
    }
  }

  /// 📄 SUMMARIZE
  static Future<String> summarize(String text) async {
    if (text.trim().isEmpty) {
      return "No content to summarize.";
    }

    return _sendRequest(
      "Summarize this page clearly in simple terms:\n\n$text",
    );
  }

  /// 🧠 EXPLAIN
  static Future<String> explain(String text) async {
    if (text.trim().isEmpty) {
      return "No content to explain.";
    }

    return _sendRequest(
      "Explain this text in a simple way like a teacher:\n\n$text",
    );
  }
}