import 'package:flutter/material.dart';
import '../services/google_books_service.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/services.dart';

class BooksSearchPage extends StatefulWidget {
  const BooksSearchPage({super.key});

  @override
  State<BooksSearchPage> createState() => _BooksSearchPageState();
}

class _BooksSearchPageState extends State<BooksSearchPage> {
  final GoogleBooksService _booksService = GoogleBooksService();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _authorController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _publisherController = TextEditingController();
  final TextEditingController _isbnController = TextEditingController();

  List<BookItem> _searchResults = [];
  bool _isLoading = false;
  bool _showAdvancedFilters = false;
  String _searchType = 'books'; // books, academic, category
  String _selectedCategory = '';

  final List<String> _categories = [
    'Fiction',
    'Non-Fiction',
    'Science',
    'Technology',
    'History',
    'Philosophy',
    'Psychology',
    'Mathematics',
    'Computer Science',
    'Literature',
    'Art',
    'Music',
    'Business',
    'Economics',
    'Politics',
    'Religion',
    'Education',
    'Medicine',
    'Engineering',
    'Architecture',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _authorController.dispose();
    _titleController.dispose();
    _subjectController.dispose();
    _publisherController.dispose();
    _isbnController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    // For category search, we don't need a search query
    if (_searchType != 'category' && _searchController.text.trim().isEmpty) {
      return;
    }

    // For category search, we need a selected category
    if (_searchType == 'category' && _selectedCategory.isEmpty) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      List<BookItem> results = [];

      switch (_searchType) {
        case 'books':
          results = await _booksService.searchBooks(
            query: _searchController.text.trim(),
            author:
                _authorController.text.trim().isNotEmpty
                    ? _authorController.text.trim()
                    : null,
            title:
                _titleController.text.trim().isNotEmpty
                    ? _titleController.text.trim()
                    : null,
            subject:
                _subjectController.text.trim().isNotEmpty
                    ? _subjectController.text.trim()
                    : null,
            publisher:
                _publisherController.text.trim().isNotEmpty
                    ? _publisherController.text.trim()
                    : null,
            isbn:
                _isbnController.text.trim().isNotEmpty
                    ? _isbnController.text.trim()
                    : null,
          );
          break;
        case 'academic':
          results = await _booksService.searchAcademicArticles(
            query: _searchController.text.trim(),
            author:
                _authorController.text.trim().isNotEmpty
                    ? _authorController.text.trim()
                    : null,
            journal:
                _publisherController.text.trim().isNotEmpty
                    ? _publisherController.text.trim()
                    : null,
          );
          break;
        case 'category':
          if (_selectedCategory.isNotEmpty) {
            results = await _booksService.searchByCategory(_selectedCategory);
          }
          break;
      }

      // Sort results to prioritize exact matches
      results = _sortResultsByRelevance(results, _searchController.text.trim());

      setState(() {
        _searchResults = results;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error searching: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Sorts search results to prioritize exact matches and relevant items
  List<BookItem> _sortResultsByRelevance(
    List<BookItem> results,
    String searchQuery,
  ) {
    if (searchQuery.isEmpty) return results;

    final query = searchQuery.toLowerCase().trim();

    final scoredResults =
        results.map((book) {
          // Calculate relevance score
          int score = 0;

          // Check title matches (highest priority)
          if (book.title.toLowerCase().contains(query)) {
            score += 100;
            // Exact title match gets highest priority
            if (book.title.toLowerCase() == query) {
              score += 1000;
            }
            // Title starts with query
            if (book.title.toLowerCase().startsWith(query)) {
              score += 500;
            }
          }

          // Check author matches
          for (String author in book.authors) {
            if (author.toLowerCase().contains(query)) {
              score += 50;
              if (author.toLowerCase() == query) {
                score += 200;
              }
              if (author.toLowerCase().startsWith(query)) {
                score += 100;
              }
            }
          }

          // Check publisher matches
          if (book.publisher != null &&
              book.publisher!.toLowerCase().contains(query)) {
            score += 30;
            if (book.publisher!.toLowerCase() == query) {
              score += 150;
            }
          }

          // Check category matches
          for (String category in book.categories) {
            if (category.toLowerCase().contains(query)) {
              score += 20;
              if (category.toLowerCase() == query) {
                score += 100;
              }
            }
          }

          // Check description matches
          if (book.description != null &&
              book.description!.toLowerCase().contains(query)) {
            score += 10;
          }

          // Bonus for books with higher ratings
          if (book.averageRating != null && book.averageRating! >= 4.0) {
            score += 5;
          }

          // Bonus for books with more ratings (popularity)
          if (book.ratingsCount != null && book.ratingsCount! >= 100) {
            score += 3;
          }

          return _ScoredBookItem(book: book, score: score);
        }).toList();

    // Sort by score descending and return only the book items
    scoredResults.sort((a, b) => b.score.compareTo(a.score));
    return scoredResults.map((scoredItem) => scoredItem.book).toList();
  }

  void _clearFilters() {
    _authorController.clear();
    _titleController.clear();
    _subjectController.clear();
    _publisherController.clear();
    _isbnController.clear();
    setState(() {
      _selectedCategory = '';
      _searchResults.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Books & Research'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        actions: [
          IconButton(
            icon: Icon(
              _showAdvancedFilters
                  ? Icons.filter_list
                  : Icons.filter_list_outlined,
            ),
            onPressed: () {
              setState(() {
                _showAdvancedFilters = !_showAdvancedFilters;
              });
            },
            tooltip: 'Advanced Filters',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Section
            Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.4,
              ),
              child: Container(
                padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 1,
                      blurRadius: 3,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Search Type Selector
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(value: 'books', label: Text('Books')),
                            ButtonSegment(
                              value: 'academic',
                              label: Text('Academic'),
                            ),
                            ButtonSegment(
                              value: 'category',
                              label: Text('Category'),
                            ),
                          ],
                          selected: {_searchType},
                          onSelectionChanged: (Set<String> newSelection) {
                            setState(() {
                              _searchType = newSelection.first;
                              _searchResults.clear();
                              _selectedCategory =
                                  ''; // Clear category when switching
                              _clearFilters(); // Clear all filters
                            });
                          },
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Main Search Bar
                      if (_searchType != 'category') ...[
                        TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText:
                                _searchType == 'books'
                                    ? 'Search for books, authors, titles...'
                                    : 'Search for articles, journals, research...',
                            prefixIcon: Icon(
                              Icons.search,
                              size: isSmallScreen ? 20 : 24,
                            ),
                            suffixIcon: IconButton(
                              icon: Icon(
                                Icons.clear,
                                size: isSmallScreen ? 20 : 24,
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchResults.clear();
                                });
                              },
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onSubmitted: (_) => _performSearch(),
                        ),
                      ] else ...[
                        // Category selection info
                        Container(
                          padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.primaryContainer.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  Theme.of(
                                    context,
                                  ).colorScheme.primaryContainer,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.category,
                                color: Theme.of(context).colorScheme.primary,
                                size: isSmallScreen ? 20 : 24,
                              ),
                              SizedBox(width: isSmallScreen ? 8 : 12),
                              Expanded(
                                child: Text(
                                  'Select a category below to browse books',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 12 : 14,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Category Dropdown (for category search)
                      if (_searchType == 'category') ...[
                        DropdownButtonFormField<String>(
                          value:
                              _selectedCategory.isEmpty
                                  ? null
                                  : _selectedCategory,
                          decoration: InputDecoration(
                            labelText: 'Select Category',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          items:
                              _categories.map((category) {
                                return DropdownMenuItem(
                                  value: category,
                                  child: Text(
                                    category,
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 12 : 14,
                                    ),
                                  ),
                                );
                              }).toList(),
                          onChanged: (value) {
                            setState(() {
                              _selectedCategory = value ?? '';
                              _searchResults.clear(); // Clear previous results
                            });
                            if (value != null) {
                              _performSearch();
                            }
                          },
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Advanced Filters
                      if (_showAdvancedFilters) ...[
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          'Advanced Filters',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),

                        // Responsive filter layout
                        if (isSmallScreen) ...[
                          // Single column layout for small screens
                          TextField(
                            controller: _authorController,
                            decoration: InputDecoration(
                              labelText: 'Author',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _titleController,
                            decoration: InputDecoration(
                              labelText: 'Title',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _subjectController,
                            decoration: InputDecoration(
                              labelText: 'Subject',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _publisherController,
                            decoration: InputDecoration(
                              labelText:
                                  _searchType == 'academic'
                                      ? 'Journal'
                                      : 'Publisher',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _isbnController,
                            decoration: InputDecoration(
                              labelText: 'ISBN',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ] else ...[
                          // Two column layout for larger screens
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _authorController,
                                  decoration: InputDecoration(
                                    labelText: 'Author',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _titleController,
                                  decoration: InputDecoration(
                                    labelText: 'Title',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _subjectController,
                                  decoration: InputDecoration(
                                    labelText: 'Subject',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _publisherController,
                                  decoration: InputDecoration(
                                    labelText:
                                        _searchType == 'academic'
                                            ? 'Journal'
                                            : 'Publisher',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _isbnController,
                            decoration: InputDecoration(
                              labelText: 'ISBN',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _clearFilters,
                                icon: Icon(
                                  Icons.clear,
                                  size: isSmallScreen ? 16 : 18,
                                ),
                                label: Text(
                                  'Clear Filters',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 12 : 14,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: _performSearch,
                                icon: Icon(
                                  Icons.search,
                                  size: isSmallScreen ? 16 : 18,
                                ),
                                label: Text(
                                  _searchType == 'category'
                                      ? 'Browse Category'
                                      : 'Search',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 12 : 14,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ] else ...[
                        // Simple Search Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _performSearch,
                            icon: Icon(
                              Icons.search,
                              size: isSmallScreen ? 18 : 20,
                            ),
                            label: Text(
                              _searchType == 'category'
                                  ? 'Browse Category'
                                  : 'Search',
                              style: TextStyle(
                                fontSize: isSmallScreen ? 12 : 14,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                vertical: isSmallScreen ? 10 : 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Results Section
            Expanded(
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: Theme.of(context).scaffoldBackgroundColor,
                child:
                    _isLoading
                        ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(
                                strokeWidth: isSmallScreen ? 2 : 3,
                              ),
                              SizedBox(height: isSmallScreen ? 12 : 16),
                              Text(
                                'Searching...',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 14 : 16,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        )
                        : _searchResults.isEmpty
                        ? _buildEmptyState()
                        : ListView.builder(
                          padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
                          itemCount: _searchResults.length,
                          itemBuilder: (context, index) {
                            final book = _searchResults[index];
                            return _buildBookCard(book);
                          },
                          physics: const AlwaysScrollableScrollPhysics(),
                        ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    return Container(
      width: double.infinity,
      height: double.infinity,
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(isSmallScreen ? 20 : 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.book_outlined,
                size: isSmallScreen ? 48 : 64,
                color: Colors.grey[400],
              ),
              SizedBox(height: isSmallScreen ? 12 : 16),
              Text(
                'Search for Books & Research',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.grey[600],
                  fontSize: isSmallScreen ? 18 : 22,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: isSmallScreen ? 6 : 8),
              Text(
                'Find books, academic articles, journals, and research papers',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.grey[500],
                  fontSize: isSmallScreen ? 12 : 14,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookCard(BookItem book) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    // Check if this is a top result (first few items)
    final isTopResult = _searchResults.indexOf(book) < 3;
    final searchQuery = _searchController.text.trim().toLowerCase();
    final isExactMatch =
        book.title.toLowerCase().contains(searchQuery) ||
        book.authors.any(
          (author) => author.toLowerCase().contains(searchQuery),
        );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showBookDetails(book),
        borderRadius: BorderRadius.circular(12),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.all(isSmallScreen ? 12 : 16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Book Cover
                      Container(
                        width: isSmallScreen ? 60 : 80,
                        height: isSmallScreen ? 90 : 120,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                        ),
                        child:
                            book.imageUrl != null
                                ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    book.imageUrl!,
                                    fit: BoxFit.cover,
                                    errorBuilder: (context, error, stackTrace) {
                                      return Icon(
                                        Icons.book,
                                        size: isSmallScreen ? 30 : 40,
                                        color: Colors.grey[600],
                                      );
                                    },
                                  ),
                                )
                                : Icon(
                                  Icons.book,
                                  size: isSmallScreen ? 30 : 40,
                                  color: Colors.grey[600],
                                ),
                      ),
                      SizedBox(width: isSmallScreen ? 12 : 16),

                      // Book Details
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              book.title,
                              style: TextStyle(
                                fontSize: isSmallScreen ? 14 : 16,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            if (book.authors.isNotEmpty) ...[
                              Text(
                                'by ${book.authors.join(', ')}',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 12 : 14,
                                  color: Colors.grey[600],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                            ],
                            if (book.publisher != null) ...[
                              Text(
                                book.publisher!,
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 10 : 12,
                                  color: Colors.grey[500],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                            ],
                            if (book.publishedDate != null) ...[
                              Text(
                                'Published: ${book.publishedDate}',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 10 : 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                            if (book.averageRating != null) ...[
                              Row(
                                children: [
                                  Icon(
                                    Icons.star,
                                    size: isSmallScreen ? 14 : 16,
                                    color: Colors.amber,
                                  ),
                                  Text(
                                    ' ${book.averageRating!.toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 10 : 12,
                                    ),
                                  ),
                                  if (book.ratingsCount != null) ...[
                                    Text(
                                      ' (${book.ratingsCount})',
                                      style: TextStyle(
                                        fontSize: isSmallScreen ? 10 : 12,
                                        color: Colors.grey[500],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                            if (book.categories.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 4,
                                runSpacing: 2,
                                children:
                                    book.categories.take(2).map((category) {
                                      return Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: isSmallScreen ? 4 : 6,
                                          vertical: isSmallScreen ? 1 : 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              Theme.of(
                                                context,
                                              ).colorScheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          category,
                                          style: TextStyle(
                                            fontSize: isSmallScreen ? 8 : 10,
                                            color:
                                                Theme.of(
                                                  context,
                                                ).colorScheme.primary,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Action Buttons
                      if (!isSmallScreen) ...[
                        Column(
                          children: [
                            IconButton(
                              onPressed: () => _showBookDetails(book),
                              icon: const Icon(Icons.info_outline),
                              tooltip: 'View Details',
                            ),
                            if (book.previewLink != null)
                              IconButton(
                                onPressed:
                                    () => _openPreview(book.previewLink!),
                                icon: const Icon(Icons.preview),
                                tooltip: 'Preview',
                              ),
                          ],
                        ),
                      ] else ...[
                        // Compact action buttons for small screens
                        Column(
                          children: [
                            IconButton(
                              onPressed: () => _showBookDetails(book),
                              icon: const Icon(Icons.info_outline, size: 20),
                              tooltip: 'View Details',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                            ),
                            if (book.previewLink != null)
                              IconButton(
                                onPressed:
                                    () => _openPreview(book.previewLink!),
                                icon: const Icon(Icons.preview, size: 20),
                                tooltip: 'Preview',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),

            // Best Match Badge
            if (isTopResult && isExactMatch && searchQuery.isNotEmpty)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmallScreen ? 6 : 8,
                    vertical: isSmallScreen ? 2 : 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star,
                        color: Colors.white,
                        size: isSmallScreen ? 12 : 14,
                      ),
                      SizedBox(width: isSmallScreen ? 2 : 4),
                      Text(
                        'Best Match',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 10 : 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showBookDetails(BookItem book) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Container(
            constraints: BoxConstraints(
              maxWidth: isSmallScreen ? screenWidth * 0.95 : 500,
              maxHeight:
                  isSmallScreen
                      ? MediaQuery.of(context).size.height * 0.8
                      : 600,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.book,
                        color: Colors.white,
                        size: isSmallScreen ? 20 : 24,
                      ),
                      SizedBox(width: isSmallScreen ? 8 : 12),
                      Expanded(
                        child: Text(
                          'Book Details',
                          style: Theme.of(
                            context,
                          ).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: isSmallScreen ? 16 : 18,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close, color: Colors.white),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Book Cover and Basic Info
                        if (isSmallScreen) ...[
                          // Single column layout for small screens
                          Center(
                            child: Container(
                              width: 80,
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                color: Colors.grey[200],
                              ),
                              child:
                                  book.imageUrl != null
                                      ? ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          book.imageUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (
                                            context,
                                            error,
                                            stackTrace,
                                          ) {
                                            return Icon(
                                              Icons.book,
                                              size: 40,
                                              color: Colors.grey[600],
                                            );
                                          },
                                        ),
                                      )
                                      : Icon(
                                        Icons.book,
                                        size: 40,
                                        color: Colors.grey[600],
                                      ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            book.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          if (book.authors.isNotEmpty) ...[
                            Text(
                              'by ${book.authors.join(', ')}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                          ],
                        ] else ...[
                          // Two column layout for larger screens
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 100,
                                height: 150,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: Colors.grey[200],
                                ),
                                child:
                                    book.imageUrl != null
                                        ? ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.network(
                                            book.imageUrl!,
                                            fit: BoxFit.cover,
                                            errorBuilder: (
                                              context,
                                              error,
                                              stackTrace,
                                            ) {
                                              return Icon(
                                                Icons.book,
                                                size: 50,
                                                color: Colors.grey[600],
                                              );
                                            },
                                          ),
                                        )
                                        : Icon(
                                          Icons.book,
                                          size: 50,
                                          color: Colors.grey[600],
                                        ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      book.title,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    if (book.authors.isNotEmpty) ...[
                                      Text(
                                        'by ${book.authors.join(', ')}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],

                        // Book Details
                        if (book.publisher != null) ...[
                          Text(
                            'Publisher: ${book.publisher}',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 14,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (book.publishedDate != null) ...[
                          Text(
                            'Published: ${book.publishedDate}',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 14,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (book.pageCount != null) ...[
                          Text(
                            'Pages: ${book.pageCount}',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 14,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        if (book.language != null) ...[
                          Text(
                            'Language: ${book.language}',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 14,
                              color: Colors.grey[500],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Description
                        if (book.description != null) ...[
                          Text(
                            'Description',
                            style: Theme.of(
                              context,
                            ).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: isSmallScreen ? 14 : 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            book.description!,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontSize: isSmallScreen ? 12 : 14),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Categories
                        if (book.categories.isNotEmpty) ...[
                          Text(
                            'Categories',
                            style: Theme.of(
                              context,
                            ).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              fontSize: isSmallScreen ? 14 : 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children:
                                book.categories.map((category) {
                                  return Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isSmallScreen ? 6 : 8,
                                      vertical: isSmallScreen ? 2 : 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          Theme.of(
                                            context,
                                          ).colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      category,
                                      style: TextStyle(
                                        fontSize: isSmallScreen ? 10 : 12,
                                        color:
                                            Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                      ),
                                    ),
                                  );
                                }).toList(),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Rating
                        if (book.averageRating != null) ...[
                          Row(
                            children: [
                              Text(
                                'Rating: ',
                                style: Theme.of(
                                  context,
                                ).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: isSmallScreen ? 14 : 16,
                                ),
                              ),
                              Icon(
                                Icons.star,
                                color: Colors.amber,
                                size: isSmallScreen ? 18 : 20,
                              ),
                              Text(
                                ' ${book.averageRating!.toStringAsFixed(1)}',
                                style: TextStyle(
                                  fontSize: isSmallScreen ? 14 : 16,
                                ),
                              ),
                              if (book.ratingsCount != null) ...[
                                Text(
                                  ' (${book.ratingsCount} ratings)',
                                  style: TextStyle(
                                    fontSize: isSmallScreen ? 12 : 14,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Action Buttons
                        Row(
                          children: [
                            if (book.previewLink != null) ...[
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    _openPreview(book.previewLink!);
                                  },
                                  icon: Icon(
                                    Icons.preview,
                                    size: isSmallScreen ? 16 : 18,
                                  ),
                                  label: Text(
                                    'Preview',
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 12 : 14,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            if (book.infoLink != null) ...[
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).pop();
                                    _openInfo(book.infoLink!);
                                  },
                                  icon: Icon(
                                    Icons.info,
                                    size: isSmallScreen ? 16 : 18,
                                  ),
                                  label: Text(
                                    'More Info',
                                    style: TextStyle(
                                      fontSize: isSmallScreen ? 12 : 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _openPreview(String url) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 600;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          elevation: 16,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: isSmallScreen ? screenWidth * 0.95 : 500,
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Theme.of(context).colorScheme.surface,
                  Theme.of(context).colorScheme.surface.withOpacity(0.95),
                ],
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Modern Header
                Container(
                  padding: EdgeInsets.all(isSmallScreen ? 20 : 24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Theme.of(context).colorScheme.primary,
                        Theme.of(context).colorScheme.primary.withOpacity(0.8),
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(24),
                      topRight: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.preview,
                          color: Colors.white,
                          size: isSmallScreen ? 20 : 24,
                        ),
                      ),
                      SizedBox(width: isSmallScreen ? 12 : 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Book Preview',
                              style: Theme.of(
                                context,
                              ).textTheme.titleLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: isSmallScreen ? 18 : 20,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Access book preview and sample pages',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.9),
                                fontSize: isSmallScreen ? 12 : 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.close,
                          color: Colors.white,
                          size: isSmallScreen ? 20 : 24,
                        ),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.2),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Preview Content
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                    child: Column(
                      children: [
                        // Quick Actions Card
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Theme.of(
                                  context,
                                ).colorScheme.primaryContainer.withOpacity(0.1),
                                Theme.of(context).colorScheme.primaryContainer
                                    .withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Theme.of(
                                context,
                              ).colorScheme.primaryContainer.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.rocket_launch,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    size: isSmallScreen ? 20 : 24,
                                  ),
                                  SizedBox(width: isSmallScreen ? 8 : 12),
                                  Text(
                                    'Quick Actions',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: isSmallScreen ? 12 : 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        _openInBrowser(url);
                                      },
                                      icon: Icon(
                                        Icons.open_in_browser,
                                        size: isSmallScreen ? 16 : 18,
                                      ),
                                      label: Text(
                                        'Open Preview',
                                        style: TextStyle(
                                          fontSize: isSmallScreen ? 12 : 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                        foregroundColor: Colors.white,
                                        padding: EdgeInsets.symmetric(
                                          vertical: isSmallScreen ? 12 : 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        elevation: 2,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: isSmallScreen ? 8 : 12),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () {
                                        Navigator.of(context).pop();
                                        _copyPreviewLink(url);
                                      },
                                      icon: Icon(
                                        Icons.copy,
                                        size: isSmallScreen ? 16 : 18,
                                      ),
                                      label: Text(
                                        'Copy Link',
                                        style: TextStyle(
                                          fontSize: isSmallScreen ? 12 : 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor:
                                            Theme.of(
                                              context,
                                            ).colorScheme.primary,
                                        side: BorderSide(
                                          color:
                                              Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                          width: 1.5,
                                        ),
                                        padding: EdgeInsets.symmetric(
                                          vertical: isSmallScreen ? 12 : 14,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: isSmallScreen ? 16 : 20),

                        // Preview Features Card
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.featured_play_list,
                                    color:
                                        Theme.of(context).colorScheme.secondary,
                                    size: isSmallScreen ? 20 : 24,
                                  ),
                                  SizedBox(width: isSmallScreen ? 8 : 12),
                                  Text(
                                    'Preview Features',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color:
                                          Theme.of(
                                            context,
                                          ).colorScheme.secondary,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: isSmallScreen ? 12 : 16),
                              Text(
                                'What you can do with this preview:',
                                style: Theme.of(
                                  context,
                                ).textTheme.bodyMedium?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurface.withOpacity(0.7),
                                ),
                              ),
                              SizedBox(height: isSmallScreen ? 12 : 16),
                              _buildModernPreviewFeature(
                                'Read sample pages',
                                Icons.menu_book,
                              ),
                              _buildModernPreviewFeature(
                                'View table of contents',
                                Icons.list,
                              ),
                              _buildModernPreviewFeature(
                                'Check book details',
                                Icons.info,
                              ),
                              _buildModernPreviewFeature(
                                'Read reviews and ratings',
                                Icons.star,
                              ),
                              _buildModernPreviewFeature(
                                'Preview cover and illustrations',
                                Icons.image,
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: isSmallScreen ? 16 : 20),

                        // Information Card
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(isSmallScreen ? 16 : 20),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.blue.withOpacity(0.1),
                                Colors.blue.withOpacity(0.05),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.blue.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.info,
                                  color: Colors.blue,
                                  size: isSmallScreen ? 16 : 18,
                                ),
                              ),
                              SizedBox(width: isSmallScreen ? 12 : 16),
                              Expanded(
                                child: Text(
                                  'Preview availability depends on the publisher and book permissions. Some books may have limited preview content.',
                                  style: TextStyle(
                                    color: Colors.blue[700],
                                    fontSize: isSmallScreen ? 12 : 14,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModernPreviewFeature(String feature, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Colors.green, size: 16),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              feature,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
          Icon(Icons.check_circle, color: Colors.green, size: 18),
        ],
      ),
    );
  }

  void _openInBrowser(String url) async {
    try {
      // Debug: Print the original URL
      print('Original URL: $url');

      // Clean and validate the URL
      String cleanUrl = url.trim();

      // Handle Google Books URLs specifically
      if (cleanUrl.contains('books.google.com')) {
        // Ensure it's a proper Google Books URL
        if (!cleanUrl.startsWith('http://') &&
            !cleanUrl.startsWith('https://')) {
          cleanUrl = 'https://$cleanUrl';
        }

        // Try alternative URL formats for Google Books
        final List<String> urlVariants = [
          cleanUrl,
          cleanUrl.replaceAll('&source=gbs_api', ''),
          cleanUrl.replaceAll('books.google.com', 'books.google.com.my'),
        ];

        // Extract book ID if available
        if (cleanUrl.contains('id=')) {
          final bookId = cleanUrl.split('id=')[1].split('&')[0];
          urlVariants.add('https://books.google.com/books?id=$bookId');
        }

        print('Trying URL variants: $urlVariants');

        for (String variant in urlVariants) {
          try {
            final Uri uri = Uri.parse(variant);
            print('Trying URI: $uri');

            final bool canLaunch = await canLaunchUrl(uri);
            print('Can launch URL: $canLaunch');

            // Try to launch even if canLaunchUrl returns false
            // Sometimes canLaunchUrl is unreliable but launchUrl still works
            bool launched = false;
            if (canLaunch) {
              launched = await launchUrl(
                uri,
                mode: LaunchMode.externalApplication,
              );
            } else {
              // Try launching anyway - canLaunchUrl can be unreliable
              try {
                launched = await launchUrl(
                  uri,
                  mode: LaunchMode.externalApplication,
                );
                print('Launch succeeded despite canLaunchUrl being false');
              } catch (e) {
                print('Launch failed: $e');
                launched = false;
              }
            }

            print('Launch result: $launched');

            if (launched) {
              return; // Successfully launched
            }
          } catch (e) {
            print('Error with variant $variant: $e');
            continue;
          }
        }

        // If all variants failed, show error
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Could not open preview. Please try copying the link.',
              ),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'Copy URL',
                onPressed: () => _copyPreviewLink(url),
              ),
            ),
          );
        }
      } else {
        // For non-Google Books URLs, ensure proper scheme
        if (!cleanUrl.startsWith('http://') &&
            !cleanUrl.startsWith('https://')) {
          cleanUrl = 'https://$cleanUrl';
        }

        print('Cleaned URL: $cleanUrl');

        final Uri uri = Uri.parse(cleanUrl);
        print('Parsed URI: $uri');

        // Check if URL can be launched
        final bool canLaunch = await canLaunchUrl(uri);
        print('Can launch URL: $canLaunch');

        // Try to launch even if canLaunchUrl returns false
        // Sometimes canLaunchUrl is unreliable but launchUrl still works
        bool launched = false;
        if (canLaunch) {
          launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        } else {
          // Try launching anyway - canLaunchUrl can be unreliable
          try {
            launched = await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
            print('Launch succeeded despite canLaunchUrl being false');
          } catch (e) {
            print('Launch failed: $e');
            launched = false;
          }
        }

        print('Launch result: $launched');

        if (!launched && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Could not open preview. Please try again.'),
              backgroundColor: Colors.orange,
              action: SnackBarAction(
                label: 'Copy URL',
                onPressed: () => _copyPreviewLink(url),
              ),
            ),
          );
        }
      }
    } catch (e) {
      print('Error launching URL: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Error opening preview. Please try copying the link.',
            ),
            backgroundColor: Colors.red,
            action: SnackBarAction(
              label: 'Copy URL',
              onPressed: () => _copyPreviewLink(url),
            ),
          ),
        );
      }
    }
  }

  void _copyPreviewLink(String url) {
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Preview link copied to clipboard'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _openInfo(String url) async {
    try {
      // Clean and validate the URL
      String cleanUrl = url.trim();

      // Ensure URL has proper scheme
      if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
        cleanUrl = 'https://$cleanUrl';
      }

      final Uri uri = Uri.parse(cleanUrl);

      // Check if URL can be launched
      final bool canLaunch = await canLaunchUrl(uri);
      print('Can launch info URL: $canLaunch');

      // Try to launch even if canLaunchUrl returns false
      // Sometimes canLaunchUrl is unreliable but launchUrl still works
      bool launched = false;
      if (canLaunch) {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } else {
        // Try launching anyway - canLaunchUrl can be unreliable
        try {
          launched = await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
          print('Info launch succeeded despite canLaunchUrl being false');
        } catch (e) {
          print('Info launch failed: $e');
          launched = false;
        }
      }

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open book info. Please try again.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening book info.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      print('Error launching info URL: $e');
    }
  }
}

/// Helper class to store book items with their relevance scores
class _ScoredBookItem {
  final BookItem book;
  final int score;

  _ScoredBookItem({required this.book, required this.score});
}
