import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/models/user_models.dart';
import 'package:readly/services/app_logger.dart';
import 'package:readly/services/firestore_service.dart';

/// User-scoped Shelves & Profile state bound to the signed-in UID.
class ShelvesProvider extends ChangeNotifier {
  ShelvesProvider({
    required FirestoreService firestoreService,
    AppLogger logger = const AppLogger(),
  })  : _firestore = firestoreService,
        _logger = logger;

  final FirestoreService _firestore;
  final AppLogger _logger;

  String? _boundUid;
  StreamSubscription<UserProfile?>? _profileSub;
  StreamSubscription<ShelvesSnapshot>? _shelvesSub;

  UserProfile? _profile;
  List<ShelfEntry> _entries = const <ShelfEntry>[];
  bool _isFromCache = false;
  bool _hasPendingWrites = false;
  String? _lastError;

  String? get boundUid => _boundUid;
  UserProfile? get profile => _profile;
  List<ShelfEntry> get entries => _entries;
  bool get isFromCache => _isFromCache;
  bool get hasPendingWrites => _hasPendingWrites;
  String? get lastError => _lastError;

  int get totalSavedCount => _entries.length;

  List<ShelfEntry> entriesByStatus(ShelfStatus status) =>
      _entries.where((e) => e.status == status).toList();

  int countByStatus(ShelfStatus status) =>
      _entries.where((e) => e.status == status).length;

  ShelfStatus? statusForWork(String workId) {
    for (final entry in _entries) {
      if (entry.workId == workId) return entry.status;
    }
    return null;
  }

  void bindUser(String uid) {
    if (_boundUid == uid) return;
    _cancelSubscriptions();
    _boundUid = uid;
    _lastError = null;

    _profileSub = _firestore.watchUserProfile(uid).listen(
      (profile) {
        _profile = profile;
        notifyListeners();
      },
      onError: (Object e, StackTrace st) {
        _logger.logUncaught(e, st);
      },
    );

    _shelvesSub = _firestore.watchUserShelves(uid).listen(
      (snapshot) {
        _entries = snapshot.entries;
        _isFromCache = snapshot.isFromCache;
        _hasPendingWrites = snapshot.hasPendingWrites;
        _lastError = null;
        notifyListeners();
      },
      onError: (Object e, StackTrace st) {
        _logger.logUncaught(e, st);
        _lastError = 'Could not load shelves right now.';
        notifyListeners();
      },
    );
  }

  /// Saves or updates [book] on [status] optimistically without blocking offline.
  Future<bool> toggleShelf(
    BookSummary book,
    ShelfStatus status, {
    String? fallbackUid,
  }) async {
    var uid = _boundUid;
    if (uid == null && fallbackUid != null) {
      bindUser(fallbackUid);
      uid = _boundUid;
    }
    if (uid == null) {
      _lastError = 'Please sign in to save books to your shelves.';
      notifyListeners();
      return false;
    }

    final currentStatus = statusForWork(book.workId);
    if (currentStatus == status) {
      return removeFromShelf(book.workId);
    }

    final previousEntries = List<ShelfEntry>.from(_entries);
    final entry = ShelfEntry.fromBookSummary(book, status);
    _entries = <ShelfEntry>[
      entry,
      ..._entries.where((e) => e.workId != book.workId),
    ];
    _lastError = null;
    notifyListeners();

    try {
      await _firestore
          .setShelfEntry(uid, entry)
          .timeout(const Duration(seconds: 2), onTimeout: () {
        // Firestore persistence queues writes locally when offline.
      });
      return true;
    } catch (e, st) {
      _logger.logUncaught(e, st);
      _entries = previousEntries;
      _lastError = 'Could not update shelf.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> removeFromShelf(String workId) async {
    final uid = _boundUid;
    if (uid == null) return false;

    final previousEntries = List<ShelfEntry>.from(_entries);
    _entries = _entries.where((e) => e.workId != workId).toList();
    _lastError = null;
    notifyListeners();

    try {
      await _firestore
          .removeShelfEntry(uid, workId)
          .timeout(const Duration(seconds: 2), onTimeout: () {});
      return true;
    } catch (e, st) {
      _logger.logUncaught(e, st);
      _entries = previousEntries;
      _lastError = 'Could not remove book from shelf.';
      notifyListeners();
      return false;
    }
  }

  Future<void> clear() async {
    await _cancelSubscriptions();
    _boundUid = null;
    _profile = null;
    _entries = const <ShelfEntry>[];
    _isFromCache = false;
    _hasPendingWrites = false;
    _lastError = null;
    notifyListeners();
  }

  Future<void> _cancelSubscriptions() async {
    await _profileSub?.cancel();
    await _shelvesSub?.cancel();
    _profileSub = null;
    _shelvesSub = null;
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    super.dispose();
  }
}
