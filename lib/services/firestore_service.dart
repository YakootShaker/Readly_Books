import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/models/user_models.dart';
import 'package:readly/services/app_logger.dart';

/// Snapshot wrapper exposing Firestore offline cache and pending-write metadata.
class ShelvesSnapshot {
  const ShelvesSnapshot({
    required this.entries,
    required this.isFromCache,
    required this.hasPendingWrites,
  });

  final List<ShelfEntry> entries;
  final bool isFromCache;
  final bool hasPendingWrites;
}

/// Snapshot wrapper for bounded book reviews.
class ReviewsSnapshot {
  const ReviewsSnapshot({
    required this.reviews,
    required this.isFromCache,
    required this.hasPendingWrites,
  });

  final List<UserReview> reviews;
  final bool isFromCache;
  final bool hasPendingWrites;
}

/// Cloud Firestore persistence service (zero Storage, zero transactions).
class FirestoreService {
  FirestoreService({
    FirebaseFirestore? firestore,
    AppLogger logger = const AppLogger(),
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _logger = logger;

  final FirebaseFirestore _db;
  final AppLogger _logger;

  Future<void> ensureUserProfile(
    User user, {
    String? fallbackName,
  }) async {
    final docRef = _db.collection('users').doc(user.uid);
    final existing = await docRef.get();
    final name = (user.displayName?.trim().isNotEmpty == true)
        ? user.displayName!.trim()
        : (fallbackName?.trim().isNotEmpty == true
            ? fallbackName!.trim()
            : 'Reader');
    final email = user.email ?? '';

    if (!existing.exists) {
      await docRef.set(<String, dynamic>{
        'displayName': name,
        'email': email,
        'avatarPresetId': 'initials_blue',
        'photoUrl': null,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      await docRef.set(<String, dynamic>{
        'displayName': name,
        'email': email,
      }, SetOptions(merge: true));
    }
    _logger.logFirestore(
      action: 'ensureUserProfile',
      path: 'users/${user.uid}',
    );
  }

  Stream<UserProfile?> watchUserProfile(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return UserProfile.fromFirestore(doc);
    });
  }

  Stream<ShelvesSnapshot> watchUserShelves(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('shelves')
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final entries = snap.docs.map(ShelfEntry.fromFirestore).toList()
        ..sort((a, b) {
          final aTime = a.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          final bTime = b.updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0);
          return bTime.compareTo(aTime);
        });
      _logger.logFirestore(
        action: 'watchUserShelves',
        path: 'users/$uid/shelves',
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
      return ShelvesSnapshot(
        entries: entries,
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
    });
  }

  Future<void> setShelfEntry(String uid, ShelfEntry entry) async {
    final path = 'users/$uid/shelves/${entry.workId}';
    await _db
        .collection('users')
        .doc(uid)
        .collection('shelves')
        .doc(entry.workId)
        .set(entry.toFirestore());
    _logger.logFirestore(action: 'setShelfEntry', path: path);
  }

  Future<void> removeShelfEntry(String uid, String workId) async {
    final path = 'users/$uid/shelves/$workId';
    await _db
        .collection('users')
        .doc(uid)
        .collection('shelves')
        .doc(workId)
        .delete();
    _logger.logFirestore(action: 'removeShelfEntry', path: path);
  }

  Stream<ReviewsSnapshot> watchBookReviews(String workId) {
    return _db
        .collection('books')
        .doc(workId)
        .collection('reviews')
        .orderBy('updatedAt', descending: true)
        .limit(AppConfig.kReviewsLimit)
        .snapshots(includeMetadataChanges: true)
        .map((snap) {
      final reviews = snap.docs.map(UserReview.fromFirestore).toList();
      _logger.logFirestore(
        action: 'watchBookReviews',
        path: 'books/$workId/reviews',
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
      return ReviewsSnapshot(
        reviews: reviews,
        isFromCache: snap.metadata.isFromCache,
        hasPendingWrites: snap.metadata.hasPendingWrites,
      );
    });
  }

  Future<void> upsertReview(String workId, UserReview review) async {
    final path = 'books/$workId/reviews/${review.uid}';
    await _db
        .collection('books')
        .doc(workId)
        .collection('reviews')
        .doc(review.uid)
        .set(review.toFirestore());
    _logger.logFirestore(action: 'upsertReview', path: path);
  }

  Future<void> deleteReview(String workId, String uid) async {
    final path = 'books/$workId/reviews/$uid';
    await _db
        .collection('books')
        .doc(workId)
        .collection('reviews')
        .doc(uid)
        .delete();
    _logger.logFirestore(action: 'deleteReview', path: path);
  }
}
