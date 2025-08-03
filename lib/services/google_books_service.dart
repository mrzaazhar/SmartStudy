import 'dart:convert';
import 'package:googleapis/books/v1.dart' as books;
import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class GoogleBooksService {
  static const String _apiKey = ApiConfig.googleBooksApiKey;
  static const String _baseUrl = ApiConfig.googleBooksBaseUrl;

  // Search for books, documents, articles, and journals
  Future<List<BookItem>> searchBooks({
    required String query,
    String? author,
    String? title,
    String? subject,
    String? publisher,
    String? isbn,
    int maxResults = 20,
    int startIndex = 0,
  }) async {
    try {
      // Build search query
      String searchQuery = query;
      if (author != null && author.isNotEmpty) {
        searchQuery += ' inauthor:"$author"';
      }
      if (title != null && title.isNotEmpty) {
        searchQuery += ' intitle:"$title"';
      }
      if (subject != null && subject.isNotEmpty) {
        searchQuery += ' subject:"$subject"';
      }
      if (publisher != null && publisher.isNotEmpty) {
        searchQuery += ' inpublisher:"$publisher"';
      }
      if (isbn != null && isbn.isNotEmpty) {
        searchQuery += ' isbn:$isbn';
      }

      final uri = Uri.parse('$_baseUrl/volumes').replace(
        queryParameters: {
          'q': searchQuery,
          'key': _apiKey,
          'maxResults': maxResults.toString(),
          'startIndex': startIndex.toString(),
          'printType': 'all', // Include books, magazines, and journals
          'orderBy': 'relevance',
        },
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List<dynamic>? ?? [];

        return items.map((item) => BookItem.fromJson(item)).toList();
      } else {
        print(
          'Error searching books: ${response.statusCode} - ${response.body}',
        );
        return [];
      }
    } catch (e) {
      print('Error searching books: $e');
      return [];
    }
  }

  // Get book details by ID
  Future<BookItem?> getBookDetails(String bookId) async {
    try {
      final uri = Uri.parse(
        '$_baseUrl/volumes/$bookId',
      ).replace(queryParameters: {'key': _apiKey});

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return BookItem.fromJson(data);
      } else {
        print(
          'Error getting book details: ${response.statusCode} - ${response.body}',
        );
        return null;
      }
    } catch (e) {
      print('Error getting book details: $e');
      return null;
    }
  }

  // Search for academic articles and journals
  Future<List<BookItem>> searchAcademicArticles({
    required String query,
    String? journal,
    String? author,
    int maxResults = 20,
  }) async {
    try {
      String searchQuery = query;
      if (journal != null && journal.isNotEmpty) {
        searchQuery += ' inauthor:"$journal"';
      }
      if (author != null && author.isNotEmpty) {
        searchQuery += ' inauthor:"$author"';
      }

      final uri = Uri.parse('$_baseUrl/volumes').replace(
        queryParameters: {
          'q': searchQuery,
          'key': _apiKey,
          'maxResults': maxResults.toString(),
          'printType': 'magazines', // Focus on journals and magazines
          'orderBy': 'relevance',
        },
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List<dynamic>? ?? [];

        return items.map((item) => BookItem.fromJson(item)).toList();
      } else {
        print(
          'Error searching academic articles: ${response.statusCode} - ${response.body}',
        );
        return [];
      }
    } catch (e) {
      print('Error searching academic articles: $e');
      return [];
    }
  }

  // Get bookshelves (categories)
  Future<List<Bookshelf>> getBookshelves() async {
    try {
      final uri = Uri.parse(
        '$_baseUrl/mylibrary/bookshelves',
      ).replace(queryParameters: {'key': _apiKey});

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List<dynamic>? ?? [];

        return items.map((item) => Bookshelf.fromJson(item)).toList();
      } else {
        print(
          'Error getting bookshelves: ${response.statusCode} - ${response.body}',
        );
        return [];
      }
    } catch (e) {
      print('Error getting bookshelves: $e');
      return [];
    }
  }

  // Search by category
  Future<List<BookItem>> searchByCategory(
    String category, {
    int maxResults = 20,
  }) async {
    try {
      final uri = Uri.parse('$_baseUrl/volumes').replace(
        queryParameters: {
          'q': 'subject:"$category"',
          'key': _apiKey,
          'maxResults': maxResults.toString(),
          'orderBy': 'relevance',
        },
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final items = data['items'] as List<dynamic>? ?? [];

        return items.map((item) => BookItem.fromJson(item)).toList();
      } else {
        print(
          'Error searching by category: ${response.statusCode} - ${response.body}',
        );
        return [];
      }
    } catch (e) {
      print('Error searching by category: $e');
      return [];
    }
  }
}

// Book Item Model
class BookItem {
  final String id;
  final String title;
  final List<String> authors;
  final String? description;
  final String? publisher;
  final String? publishedDate;
  final int? pageCount;
  final List<String> categories;
  final double? averageRating;
  final int? ratingsCount;
  final String? imageUrl;
  final String? previewLink;
  final String? infoLink;
  final String? webReaderLink;
  final String? pdfLink;
  final String? epubLink;
  final String? printType;
  final String? language;

  BookItem({
    required this.id,
    required this.title,
    required this.authors,
    this.description,
    this.publisher,
    this.publishedDate,
    this.pageCount,
    required this.categories,
    this.averageRating,
    this.ratingsCount,
    this.imageUrl,
    this.previewLink,
    this.infoLink,
    this.webReaderLink,
    this.pdfLink,
    this.epubLink,
    this.printType,
    this.language,
  });

  factory BookItem.fromJson(Map<String, dynamic> json) {
    final volumeInfo = json['volumeInfo'] as Map<String, dynamic>? ?? {};
    final imageLinks = volumeInfo['imageLinks'] as Map<String, dynamic>? ?? {};
    final accessInfo = json['accessInfo'] as Map<String, dynamic>? ?? {};

    final previewLink = volumeInfo['previewLink'] as String?;
    final infoLink = volumeInfo['infoLink'] as String?;
    
    // Debug: Print the URLs being parsed
    print('Book: ${volumeInfo['title']}');
    print('Preview Link: $previewLink');
    print('Info Link: $infoLink');

    return BookItem(
      id: json['id'] as String? ?? '',
      title: volumeInfo['title'] as String? ?? 'Unknown Title',
      authors: (volumeInfo['authors'] as List<dynamic>?)?.cast<String>() ?? [],
      description: volumeInfo['description'] as String?,
      publisher: volumeInfo['publisher'] as String?,
      publishedDate: volumeInfo['publishedDate'] as String?,
      pageCount: volumeInfo['pageCount'] as int?,
      categories:
          (volumeInfo['categories'] as List<dynamic>?)?.cast<String>() ?? [],
      averageRating: (volumeInfo['averageRating'] as num?)?.toDouble(),
      ratingsCount: volumeInfo['ratingsCount'] as int?,
      imageUrl: imageLinks['thumbnail'] as String?,
      previewLink: previewLink,
      infoLink: infoLink,
      webReaderLink: accessInfo['webReaderLink'] as String?,
      pdfLink: accessInfo['pdf']?['acsTokenLink'] as String?,
      epubLink: accessInfo['epub']?['acsTokenLink'] as String?,
      printType: volumeInfo['printType'] as String?,
      language: volumeInfo['language'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'authors': authors,
      'description': description,
      'publisher': publisher,
      'publishedDate': publishedDate,
      'pageCount': pageCount,
      'categories': categories,
      'averageRating': averageRating,
      'ratingsCount': ratingsCount,
      'imageUrl': imageUrl,
      'previewLink': previewLink,
      'infoLink': infoLink,
      'webReaderLink': webReaderLink,
      'pdfLink': pdfLink,
      'epubLink': epubLink,
      'printType': printType,
      'language': language,
    };
  }
}

// Bookshelf Model
class Bookshelf {
  final String id;
  final String title;
  final String description;
  final int volumeCount;

  Bookshelf({
    required this.id,
    required this.title,
    required this.description,
    required this.volumeCount,
  });

  factory Bookshelf.fromJson(Map<String, dynamic> json) {
    return Bookshelf(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      volumeCount: json['volumeCount'] as int? ?? 0,
    );
  }
}
