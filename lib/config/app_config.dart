/// Compile-time configuration constants and feature flags for Readly.
class AppConfig {
  const AppConfig._();

  /// Gate 2 feature flag: enables the per-book Book Club Chat tab.
  static const bool kEnableBookClubChat = true;

  static const String kOpenLibraryBaseUrl = 'https://openlibrary.org';
  static const String kOpenLibraryCoversBaseUrl =
      'https://covers.openlibrary.org/b/id';
  static const String kOpenLibraryUserAgent =
      'Readly/1.0 (yakoot537@gmail.com)';

  static const Duration kHttpTimeout = Duration(seconds: 8);
  static const Duration kSearchDebounce = Duration(milliseconds: 450);
  static const int kMinSearchLength = 2;
  static const int kDiscoverPageSize = 15;
  static const int kReviewsLimit = 20;
  static const int kChatMessagesLimit = 30;
  static const int kCacheSchemaVersion = 1;

  static const List<String> kDiscoverSubjects = <String>[
    'fiction',
    'science_fiction',
    'mystery',
    'history',
    'biography',
  ];

  static String subjectLabel(String subject) {
    switch (subject) {
      case 'fiction':
        return 'Fiction';
      case 'science_fiction':
        return 'Sci-Fi';
      case 'mystery':
        return 'Mystery';
      case 'history':
        return 'History';
      case 'biography':
        return 'Bio';
      default:
        return subject;
    }
  }
}
