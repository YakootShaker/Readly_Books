import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/models/async_state.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/services/local_cache_service.dart';
import 'package:readly/services/open_library_service.dart';

/// State controller for curated Discover subjects and debounced live Search.
class DiscoverProvider extends ChangeNotifier {
  DiscoverProvider({
    required OpenLibraryService openLibraryService,
    required LocalCacheService cacheService,
  })  : _openLibrary = openLibraryService,
        _cache = cacheService;

  final OpenLibraryService _openLibrary;
  final LocalCacheService _cache;

  String _selectedSubject = AppConfig.kDiscoverSubjects.first;
  bool _isSearchMode = false;
  String _searchQuery = '';

  AsyncState<List<BookSummary>> _discoverState =
      const AsyncState<List<BookSummary>>.idle();
  AsyncState<List<BookSummary>> _searchState =
      const AsyncState<List<BookSummary>>.idle();

  Timer? _debounceTimer;
  int _searchSeq = 0;

  String get selectedSubject => _selectedSubject;
  bool get isSearchMode => _isSearchMode;
  String get searchQuery => _searchQuery;
  AsyncState<List<BookSummary>> get discoverState => _discoverState;
  AsyncState<List<BookSummary>> get searchState => _searchState;

  void enterSearchMode() {
    if (_isSearchMode) return;
    _isSearchMode = true;
    notifyListeners();
  }

  void exitSearchMode() {
    if (!_isSearchMode) return;
    _debounceTimer?.cancel();
    _searchSeq++;
    _isSearchMode = false;
    _searchQuery = '';
    _searchState = const AsyncState<List<BookSummary>>.idle();
    notifyListeners();
  }

  Future<void> selectSubject(String subject) async {
    if (_selectedSubject == subject && _discoverState.hasData) {
      return;
    }
    await loadDiscover(subject: subject);
  }

  Future<void> loadDiscover({
    String? subject,
    bool forceRefresh = false,
  }) async {
    final targetSubject = subject ?? _selectedSubject;
    _selectedSubject = targetSubject;

    final cached = await _cache.readDiscoverCache(targetSubject);
    if (cached != null && cached.items.isNotEmpty) {
      _discoverState = AsyncState<List<BookSummary>>.data(
        cached.items,
        isStaleCache: false,
        isRefreshing: true,
      );
      notifyListeners();
    } else if (!forceRefresh) {
      _discoverState = const AsyncState<List<BookSummary>>.loading();
      notifyListeners();
    }

    try {
      final fresh = await _openLibrary.fetchSubjectBooks(targetSubject);
      await _cache.writeDiscoverCache(targetSubject, fresh);
      if (_selectedSubject == targetSubject) {
        _discoverState = AsyncState<List<BookSummary>>.data(fresh);
        notifyListeners();
      }
    } on OpenLibraryException catch (e) {
      if (_selectedSubject != targetSubject) return;
      if (cached != null && cached.items.isNotEmpty) {
        // Non-destructive offline UX: keep cached cards visible with banner.
        _discoverState = AsyncState<List<BookSummary>>.error(
          e.failure,
          cachedData: cached.items,
        );
      } else {
        _discoverState = AsyncState<List<BookSummary>>.error(e.failure);
      }
      notifyListeners();
    }
  }

  void onSearchChanged(String raw) {
    _searchQuery = raw;
    _debounceTimer?.cancel();

    final trimmed = raw.trim();
    if (trimmed.length < AppConfig.kMinSearchLength) {
      _searchSeq++;
      _searchState = const AsyncState<List<BookSummary>>.idle();
      notifyListeners();
      return;
    }

    _debounceTimer = Timer(AppConfig.kSearchDebounce, () {
      _executeSearch(trimmed);
    });
  }

  Future<void> retrySearch() async {
    final trimmed = _searchQuery.trim();
    if (trimmed.length < AppConfig.kMinSearchLength) return;
    await _executeSearch(trimmed);
  }

  Future<void> _executeSearch(String query) async {
    final seq = ++_searchSeq;
    _searchState = const AsyncState<List<BookSummary>>.loading();
    notifyListeners();

    try {
      final results = await _openLibrary.searchBooks(query);
      if (seq != _searchSeq) return;
      _searchState = AsyncState<List<BookSummary>>.data(results);
      notifyListeners();
    } on OpenLibraryException catch (e) {
      if (seq != _searchSeq) return;
      _searchState = AsyncState<List<BookSummary>>.error(e.failure);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}
