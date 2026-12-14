import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/models/work_id.dart';

/// Fixed personal reading shelf statuses.
enum ShelfStatus {
  wantToRead('want_to_read', 'Want to Read'),
  reading('reading', 'Reading'),
  finished('finished', 'Finished');

  const ShelfStatus(this.firestoreKey, this.label);

  final String firestoreKey;
  final String label;

  static ShelfStatus fromKey(String? key) {
    for (final value in values) {
      if (value.firestoreKey == key) return value;
    }
    return ShelfStatus.wantToRead;
  }
}

/// Denormalized shelf entry stored at `users/{uid}/shelves/{workId}`.
class ShelfEntry {
  const ShelfEntry({
    required this.workId,
    required this.title,
    required this.authors,
    required this.status,
    this.coverId,
    this.firstPublishYear,
    this.schemaVersion = 1,
    this.updatedAt,
  });

  final String workId;
  final String title;
  final List<String> authors;
  final int? coverId;
  final int? firstPublishYear;
  final ShelfStatus status;
  final int schemaVersion;
  final DateTime? updatedAt;

  String get displayAuthors =>
      authors.isEmpty ? 'Unknown Author' : authors.join(', ');

  factory ShelfEntry.fromBookSummary(
    BookSummary book,
    ShelfStatus status,
  ) {
    return ShelfEntry(
      workId: WorkId.normalize(book.workId),
      title: book.title,
      authors: book.authors,
      coverId: book.coverId,
      firstPublishYear: book.firstPublishYear,
      status: status,
    );
  }

  factory ShelfEntry.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final workId = WorkId.tryNormalize(data['workId']?.toString()) ??
        WorkId.normalize(doc.id);
    final rawAuthors = data['authorNames'];
    final authors = rawAuthors is List
        ? rawAuthors
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    final timestamp = data['updatedAt'];
    return ShelfEntry(
      workId: workId,
      title: (data['title'] as String?)?.trim().isNotEmpty == true
          ? (data['title'] as String).trim()
          : 'Untitled Book',
      authors: authors,
      coverId: (data['coverId'] as num?)?.toInt(),
      firstPublishYear: (data['firstPublishYear'] as num?)?.toInt(),
      status: ShelfStatus.fromKey(data['status']?.toString()),
      schemaVersion: (data['schemaVersion'] as num?)?.toInt() ?? 1,
      updatedAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => <String, dynamic>{
        'workId': workId,
        'title': title,
        'authorNames': authors,
        'coverId': coverId,
        'firstPublishYear': firstPublishYear,
        'status': status.firestoreKey,
        'schemaVersion': 1,
        'updatedAt': FieldValue.serverTimestamp(),
      };

  BookSummary toBookSummary() => BookSummary(
        workId: workId,
        title: title,
        authors: authors,
        coverId: coverId,
        firstPublishYear: firstPublishYear,
      );
}

/// Community book rating & review stored at `books/{workId}/reviews/{uid}`.
class UserReview {
  const UserReview({
    required this.uid,
    required this.authorName,
    required this.rating,
    required this.comment,
    this.updatedAt,
  });

  final String uid;
  final String authorName;
  final int rating;
  final String comment;
  final DateTime? updatedAt;

  factory UserReview.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final timestamp = data['updatedAt'];
    final rawRating = (data['rating'] as num?)?.toInt() ?? 5;
    return UserReview(
      uid: (data['uid'] as String?) ?? doc.id,
      authorName: (data['authorName'] as String?)?.trim().isNotEmpty == true
          ? (data['authorName'] as String).trim()
          : 'Reader',
      rating: rawRating.clamp(1, 5),
      comment: (data['comment'] as String?) ?? '',
      updatedAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }

  Map<String, dynamic> toFirestore() => <String, dynamic>{
        'uid': uid,
        'authorName': authorName,
        'rating': rating,
        'comment': comment,
        'updatedAt': FieldValue.serverTimestamp(),
      };
}

/// Text-only user profile stored at `users/{uid}`.
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.email,
    this.avatarPresetId = 'initials_blue',
    this.photoUrl,
    this.createdAt,
  });

  final String uid;
  final String displayName;
  final String email;
  final String avatarPresetId;
  final String? photoUrl;
  final DateTime? createdAt;

  /// Deterministic initials for the text-only profile avatar.
  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : 'R';
    }
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? <String, dynamic>{};
    final timestamp = data['createdAt'];
    return UserProfile(
      uid: doc.id,
      displayName: (data['displayName'] as String?) ?? 'Reader',
      email: (data['email'] as String?) ?? '',
      avatarPresetId: (data['avatarPresetId'] as String?) ?? 'initials_blue',
      photoUrl: data['photoUrl'] as String?,
      createdAt: timestamp is Timestamp ? timestamp.toDate() : null,
    );
  }
}
