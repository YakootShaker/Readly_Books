import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:readly/models/async_state.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/models/user_models.dart';
import 'package:readly/services/app_logger.dart';
import 'package:readly/services/firestore_service.dart';
import 'package:readly/services/open_library_service.dart';

/// Per-screen controller for [BookDetailScreen] hydrating synopsis and reviews.
class BookDetailProvider extends ChangeNotifier {
  BookDetailProvider({
    required OpenLibraryService openLibraryService,
    required FirestoreService firestoreService,
    AppLogger logger = const AppLogger(),
  })  : _openLibrary = openLibraryService,
        _firestore = firestoreService,
        _logger = logger;

  final OpenLibraryService _openLibrary;
  final FirestoreService _firestore;
  final AppLogger _logger;

  late BookSummary _summary;
  AsyncState<BookDetail> _detailState = const AsyncState<BookDetail>.idle();
  List<UserReview> _reviews = const <UserReview>[];
  bool _reviewsFromCache = false;
  bool _hasPendingWrites = false;
  bool _isSubmitting = false;
  String? _reviewError;

  StreamSubscription<ReviewsSnapshot>? _reviewsSub;

  BookSummary get summary => _summary;
  AsyncState<BookDetail> get detailState => _detailState;
  List<UserReview> get reviews => _reviews;
  bool get reviewsFromCache => _reviewsFromCache;
  bool get hasPendingWrites => _hasPendingWrites;
  bool get isSubmitting => _isSubmitting;
  String? get reviewError => _reviewError;

  int get reviewCount => _reviews.length;

  double? get averageRating {
    if (_reviews.isEmpty) return null;
    final total = _reviews.fold<int>(0, (sum, r) => sum + r.rating);
    return total / _reviews.length;
  }

  UserReview? reviewForUser(String? uid) {
    if (uid == null) return null;
    for (final review in _reviews) {
      if (review.uid == uid) return review;
    }
    return null;
  }

  Future<void> load(BookSummary summary) async {
    _summary = summary;
    _reviewsSub?.cancel();
    _reviewsSub = _firestore.watchBookReviews(summary.workId).listen(
      (snapshot) {
        _reviews = snapshot.reviews;
        _reviewsFromCache = snapshot.isFromCache;
        _hasPendingWrites = snapshot.hasPendingWrites;
        notifyListeners();
      },
      onError: (Object e, StackTrace st) {
        _logger.logUncaught(e, st);
      },
    );
    await retryDetail();
  }

  Future<void> retryDetail() async {
    _detailState = const AsyncState<BookDetail>.loading();
    notifyListeners();

    try {
      final detail = await _openLibrary.fetchWorkDetail(_summary);
      _detailState = AsyncState<BookDetail>.data(detail);
    } on OpenLibraryException catch (e) {
      _detailState = AsyncState<BookDetail>.error(e.failure);
    }
    notifyListeners();
  }

  Future<bool> submitReview({
    required String uid,
    required String authorName,
    required int rating,
    required String comment,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    _reviewError = null;
    notifyListeners();

    final trimmedComment = comment.trim();
    final safeComment = trimmedComment.length > 500
        ? trimmedComment.substring(0, 500)
        : trimmedComment;
    final review = UserReview(
      uid: uid,
      authorName: authorName.trim().isEmpty ? 'Reader' : authorName.trim(),
      rating: rating.clamp(1, 5),
      comment: safeComment,
    );

    try {
      await _firestore
          .upsertReview(_summary.workId, review)
          .timeout(const Duration(seconds: 2), onTimeout: () {
        // Non-blocking offline write queued in Firestore disk cache.
      });
      return true;
    } catch (e, st) {
      _logger.logUncaught(e, st);
      _reviewError = 'Could not save review. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> deleteOwnReview(String uid) async {
    if (_isSubmitting) return;
    _isSubmitting = true;
    _reviewError = null;
    notifyListeners();

    try {
      await _firestore
          .deleteReview(_summary.workId, uid)
          .timeout(const Duration(seconds: 2), onTimeout: () {});
    } catch (e, st) {
      _logger.logUncaught(e, st);
      _reviewError = 'Could not delete review.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _reviewsSub?.cancel();
    super.dispose();
  }
}
