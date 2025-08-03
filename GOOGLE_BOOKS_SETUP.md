# Google Books API Setup Guide

This guide will help you set up the Google Books API for your SmartStudy app.

## Step 1: Google Cloud Console Setup

### 1.1 Create or Access Google Cloud Project
1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Click on the project dropdown at the top
3. Create a new project or select an existing one

### 1.2 Enable Google Books API
1. In the left sidebar, click "APIs & Services" → "Library"
2. Search for "Google Books API"
3. Click on "Google Books API" from the search results
4. Click the "Enable" button
5. Wait for the API to be enabled

### 1.3 Create API Key
1. Go to "APIs & Services" → "Credentials"
2. Click "Create Credentials" → "API Key"
3. Copy the generated API key
4. (Optional) Click "Restrict Key" to limit usage to Google Books API

## Step 2: Configure Your App

### 2.1 Update API Key
1. Open `lib/config/api_config.dart`
2. Replace `'YOUR_GOOGLE_BOOKS_API_KEY'` with your actual API key:

```dart
static const String googleBooksApiKey = 'AIzaSyB...'; // Your actual API key
```

### 2.2 Test the Integration
1. Run your app: `flutter run`
2. Navigate to the Books & Research section
3. Try searching for books, articles, or journals

## Step 3: Features Available

### 3.1 Search Types
- **Books**: General book search with filters
- **Academic**: Focus on academic articles and journals
- **Category**: Browse books by category

### 3.2 Advanced Filters
- Author search
- Title search
- Subject/Genre search
- Publisher search
- ISBN search

### 3.3 Book Information
- Book covers
- Author information
- Publication details
- Ratings and reviews
- Categories
- Preview links
- Download links (if available)

## Step 4: API Usage Limits

### 4.1 Free Tier Limits
- 1,000 requests per day
- 100 requests per 100 seconds per user
- 1,000 requests per 100 seconds per IP

### 4.2 Best Practices
- Implement caching for search results
- Use pagination for large result sets
- Handle API errors gracefully
- Monitor usage to stay within limits

## Step 5: Security Considerations

### 5.1 API Key Security
- Never commit API keys to public repositories
- Use environment variables in production
- Restrict API key usage to specific domains/IPs
- Monitor API key usage regularly

### 5.2 Data Privacy
- Google Books API doesn't require user authentication
- No personal data is collected
- Search queries are logged by Google for analytics

## Step 6: Troubleshooting

### 6.1 Common Issues

**"API key not valid"**
- Check if the API key is correctly set in `api_config.dart`
- Verify the API key is not restricted to specific domains

**"API not enabled"**
- Go to Google Cloud Console → APIs & Services → Library
- Enable Google Books API

**"Quota exceeded"**
- Check your API usage in Google Cloud Console
- Implement rate limiting in your app
- Consider upgrading to a paid plan

**"No results found"**
- Try different search terms
- Check if the search query is valid
- Verify the API is working with a simple test

### 6.2 Testing the API

You can test the API directly using curl:

```bash
curl "https://www.googleapis.com/books/v1/volumes?q=flutter&key=YOUR_API_KEY"
```

## Step 7: Advanced Features

### 7.1 Custom Search Filters
You can extend the search functionality by adding more filters:

```dart
// Add to GoogleBooksService
Future<List<BookItem>> searchWithCustomFilters({
  required String query,
  String? language,
  String? dateFrom,
  String? dateTo,
  bool? freeEbooksOnly,
}) async {
  // Implementation
}
```

### 7.2 Caching Implementation
Implement caching to improve performance:

```dart
// Add caching to reduce API calls
final Map<String, List<BookItem>> _searchCache = {};

Future<List<BookItem>> searchBooksWithCache(String query) async {
  if (_searchCache.containsKey(query)) {
    return _searchCache[query]!;
  }
  
  final results = await searchBooks(query: query);
  _searchCache[query] = results;
  return results;
}
```

### 7.3 Offline Support
Consider implementing offline support for previously searched books:

```dart
// Save search results to local storage
Future<void> saveSearchResults(String query, List<BookItem> results) async {
  // Implementation using shared_preferences or hive
}
```

## Step 8: Production Deployment

### 8.1 Environment Variables
For production, use environment variables:

```dart
// In api_config.dart
static const String googleBooksApiKey = String.fromEnvironment(
  'GOOGLE_BOOKS_API_KEY',
  defaultValue: 'YOUR_API_KEY',
);
```

### 8.2 Build Configuration
Add to your build configuration:

```yaml
# In your CI/CD pipeline
flutter build apk --dart-define=GOOGLE_BOOKS_API_KEY=$GOOGLE_BOOKS_API_KEY
```

## Step 9: Monitoring and Analytics

### 9.1 API Usage Monitoring
- Set up alerts in Google Cloud Console
- Monitor request patterns
- Track popular searches

### 9.2 App Analytics
- Track which books are most viewed
- Monitor search patterns
- Analyze user engagement

## Support

If you encounter issues:
1. Check the [Google Books API Documentation](https://developers.google.com/books/docs/v1/using)
2. Review the [API Reference](https://developers.google.com/books/docs/v1/reference)
3. Check the [Google Cloud Console](https://console.cloud.google.com/) for usage and errors 