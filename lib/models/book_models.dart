import 'package:readly/config/app_config.dart';
import 'package:readly/models/work_id.dart';

/// Compact book representation used in Discover feeds, Search results, and Shelves.
class BookSummary {
  const BookSummary({
    required this.workId,
    required this.title,
    required this.authors,
    this.coverId,
    this.firstPublishYear,
    this.openLibraryRating,
    this.editionCount,
  });

  final String workId;
  final String title;
  final List<String> authors;
  final int? coverId;
  final int? firstPublishYear;
  final double? openLibraryRating;
  final int? editionCount;

  String get displayAuthors =>
      authors.isEmpty ? 'Unknown Author' : authors.join(', ');

  String? get coverUrl {
    final id = coverId;
    if (id == null || id <= 0) return null;
    return '${AppConfig.kOpenLibraryCoversBaseUrl}/$id-M.jpg?default=false';
  }

  /// Parses an entry from `/subjects/{subject}.json` `works[]`.
  factory BookSummary.fromSubjectJson(Map<String, dynamic> json) {
    final workId = WorkId.normalize(json['key']?.toString() ?? '');
    final title = _parseTitle(json['title']);
    final rawAuthors = json['authors'];
    final authors = <String>[];
    if (rawAuthors is List) {
      for (final item in rawAuthors) {
        if (item is Map && item['name'] is String) {
          final name = (item['name'] as String).trim();
          if (name.isNotEmpty) authors.add(name);
        }
      }
    }
    final coverId = _parsePositiveInt(json['cover_id']);
    final year = _parseInt(json['first_publish_year']);
    final editionCount = _parseInt(json['edition_count']);
    return BookSummary(
      workId: workId,
      title: title,
      authors: authors,
      coverId: coverId,
      firstPublishYear: year,
      editionCount: editionCount,
    );
  }

  /// Parses an entry from `/search.json` `docs[]`.
  factory BookSummary.fromSearchJson(Map<String, dynamic> json) {
    final workId = WorkId.normalize(json['key']?.toString() ?? '');
    final title = _parseTitle(json['title']);
    final rawAuthors = json['author_name'];
    final authors = <String>[];
    if (rawAuthors is List) {
      for (final item in rawAuthors) {
        if (item is String && item.trim().isNotEmpty) {
          authors.add(item.trim());
        }
      }
    }
    final coverId = _parsePositiveInt(json['cover_i']);
    final year = _parseInt(json['first_publish_year']);
    final editionCount = _parseInt(json['edition_count']);
    final ratingRaw = json['ratings_average'];
    final rating = ratingRaw is num ? ratingRaw.toDouble() : null;
    return BookSummary(
      workId: workId,
      title: title,
      authors: authors,
      coverId: coverId,
      firstPublishYear: year,
      openLibraryRating: rating,
      editionCount: editionCount,
    );
  }

  /// Parses an entry persisted in `SharedPreferences` local Discover cache.
  factory BookSummary.fromCacheJson(Map<String, dynamic> json) {
    final workId = WorkId.normalize(json['workId']?.toString() ?? '');
    final rawAuthors = json['authors'];
    final authors = rawAuthors is List
        ? rawAuthors
            .whereType<String>()
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : <String>[];
    return BookSummary(
      workId: workId,
      title: _parseTitle(json['title']),
      authors: authors,
      coverId: _parsePositiveInt(json['coverId']),
      firstPublishYear: _parseInt(json['firstPublishYear']),
      openLibraryRating: (json['openLibraryRating'] as num?)?.toDouble(),
      editionCount: _parseInt(json['editionCount']),
    );
  }

  Map<String, dynamic> toCacheJson() => <String, dynamic>{
        'workId': workId,
        'title': title,
        'authors': authors,
        'coverId': coverId,
        'firstPublishYear': firstPublishYear,
        'openLibraryRating': openLibraryRating,
        'editionCount': editionCount,
      };

  static String _parseTitle(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return raw.trim();
    }
    return 'Untitled Book';
  }

  static int? _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return null;
  }

  static int? _parsePositiveInt(dynamic raw) {
    final value = _parseInt(raw);
    if (value == null || value <= 0) return null;
    return value;
  }
}

/// Full book details hydrated from `/works/{workId}.json` with [BookSummary] fallback.
class BookDetail {
  const BookDetail({
    required this.workId,
    required this.title,
    required this.authors,
    this.coverId,
    this.firstPublishYear,
    this.description,
    this.subjects = const <String>[],
  });

  final String workId;
  final String title;
  final List<String> authors;
  final int? coverId;
  final int? firstPublishYear;
  final String? description;
  final List<String> subjects;

  String get displayDescription =>
      (description == null || description!.trim().isEmpty)
          ? 'No description available.'
          : description!.trim();

  /// Hydrates a [BookDetail] from `/works/{workId}.json` while preserving
  /// forwarded metadata from [fallback].
  factory BookDetail.fromWorkJson(
    Map<String, dynamic> json,
    BookSummary fallback,
  ) {
    final rawKey = json['key']?.toString();
    final workId = WorkId.tryNormalize(rawKey) ?? fallback.workId;
    final rawTitle = json['title'];
    final title = (rawTitle is String && rawTitle.trim().isNotEmpty)
        ? rawTitle.trim()
        : fallback.title;

    int? coverId = fallback.coverId;
    if (coverId == null && json['covers'] is List) {
      for (final item in (json['covers'] as List)) {
        if (item is int && item > 0) {
          coverId = item;
          break;
        }
      }
    }

    final description = _parseDescription(json['description']);
    final subjects = <String>[];
    if (json['subjects'] is List) {
      for (final item in (json['subjects'] as List)) {
        if (item is String && item.trim().isNotEmpty) {
          subjects.add(item.trim());
          if (subjects.length >= 8) break;
        }
      }
    }

    return BookDetail(
      workId: workId,
      title: title,
      authors: fallback.authors,
      coverId: coverId,
      firstPublishYear: fallback.firstPublishYear,
      description: description,
      subjects: subjects,
    );
  }

  static String? _parseDescription(dynamic raw) {
    if (raw is String) {
      final trimmed = raw.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (raw is Map && raw['value'] is String) {
      final trimmed = (raw['value'] as String).trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }
}
