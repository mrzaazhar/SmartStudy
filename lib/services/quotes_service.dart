import 'dart:convert';
import 'package:http/http.dart' as http;

class Quote {
  final String content;
  final String author;
  final List<String> tags;

  Quote({required this.content, required this.author, required this.tags});

  factory Quote.fromJson(Map<String, dynamic> json) {
    return Quote(
      content: json['content'] ?? '',
      author: json['author'] ?? 'Unknown',
      tags: List<String>.from(json['tags'] ?? []),
    );
  }
}

class QuotesService {
  static const String baseUrl = 'https://api.quotable.io';

  // Get a random motivational quote
  static Future<Quote> getRandomQuote() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/random?tags=motivation|success|inspiration'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Quote.fromJson(data);
      } else {
        // Return a fallback quote if API fails
        return Quote(
          content: "Stay focused, stay motivated!",
          author: "Smart Study",
          tags: ["motivation"],
        );
      }
    } catch (e) {
      // Return fallback quote on error
      return Quote(
        content: "Every study session brings you closer to your goals.",
        author: "Smart Study",
        tags: ["motivation"],
      );
    }
  }

  // Get a quote by category
  static Future<Quote> getQuoteByCategory(String category) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/random?tags=$category'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return Quote.fromJson(data);
      } else {
        return getRandomQuote();
      }
    } catch (e) {
      return getRandomQuote();
    }
  }

  // Get study-specific quotes
  static Future<Quote> getStudyQuote() async {
    return getQuoteByCategory('education|learning|success');
  }

  // Get break-specific quotes
  static Future<Quote> getBreakQuote() async {
    return getQuoteByCategory('relaxation|mindfulness|balance');
  }
}
