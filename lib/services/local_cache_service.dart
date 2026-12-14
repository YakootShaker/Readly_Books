import 'dart:convert';

import 'package:readly/config/app_config.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/services/app_logger.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Envelope returned from [LocalCacheService.readDiscoverCache].
class CachedDiscoverFeed {
  const CachedDiscoverFeed({
    required this.subject,
    required this.cachedAt,
    required this.items,
  });

  final String subject;
  final DateTime cachedAt;
  final List<BookSummary> items;
}

/// Versioned `SharedPreferences` JSON cache for Discover subject feeds.
class LocalCacheService {
  LocalCacheService(
    this._prefs, {
    AppLogger logger = const AppLogger(),
  }) : _logger = logger;

  final SharedPreferences _prefs;
  final AppLogger _logger;

  static String _keyForSubject(String subject) =>
      'readly_discover_v${AppConfig.kCacheSchemaVersion}_$subject';

  /// Reads the cached feed for [subject].
  /// Returns `null` and wipes the entry cleanly on schema mismatch or corrupt JSON.
  Future<CachedDiscoverFeed?> readDiscoverCache(String subject) async {
    final key = _keyForSubject(subject);
    final raw = _prefs.getString(key);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Root cache value is not a JSON object');
      }
      final version = decoded['schemaVersion'];
      if (version != AppConfig.kCacheSchemaVersion) {
        throw FormatException('Schema version mismatch: $version');
      }
      final cachedAtRaw = decoded['cachedAt']?.toString() ?? '';
      final cachedAt = DateTime.tryParse(cachedAtRaw) ?? DateTime.now().toUtc();
      final rawItems = decoded['items'];
      if (rawItems is! List) {
        throw const FormatException('Missing items list in cache envelope');
      }
      final items = <BookSummary>[];
      for (final item in rawItems) {
        if (item is Map<String, dynamic>) {
          items.add(BookSummary.fromCacheJson(item));
        } else if (item is Map) {
          items.add(
            BookSummary.fromCacheJson(Map<String, dynamic>.from(item)),
          );
        }
      }
      _logger.logCache(
        action: 'readDiscoverCache',
        key: key,
        detail: 'hit count=${items.length}',
      );
      return CachedDiscoverFeed(
        subject: subject,
        cachedAt: cachedAt,
        items: items,
      );
    } catch (e) {
      _logger.logCache(
        action: 'readDiscoverCache',
        key: key,
        detail: 'corrupt_or_stale_wiped error=$e',
      );
      await _prefs.remove(key);
      return null;
    }
  }

  /// Writes [items] for [subject] inside a versioned JSON envelope.
  Future<void> writeDiscoverCache(
    String subject,
    List<BookSummary> items,
  ) async {
    final key = _keyForSubject(subject);
    final payload = jsonEncode(<String, dynamic>{
      'schemaVersion': AppConfig.kCacheSchemaVersion,
      'cachedAt': DateTime.now().toUtc().toIso8601String(),
      'subject': subject,
      'items': items.map((e) => e.toCacheJson()).toList(),
    });
    await _prefs.setString(key, payload);
    _logger.logCache(
      action: 'writeDiscoverCache',
      key: key,
      detail: 'saved count=${items.length}',
    );
  }

  Future<void> clearAll() async {
    for (final subject in AppConfig.kDiscoverSubjects) {
      await _prefs.remove(_keyForSubject(subject));
    }
  }
}
