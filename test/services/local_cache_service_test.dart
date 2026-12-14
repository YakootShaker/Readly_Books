import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/services/local_cache_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LocalCacheService', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('round-trips Discover feed envelope cleanly', () async {
      final prefs = await SharedPreferences.getInstance();
      final cache = LocalCacheService(prefs);
      const books = <BookSummary>[
        BookSummary(
          workId: 'OL45804W',
          title: 'Dune',
          authors: <String>['Frank Herbert'],
          coverId: 12345,
          firstPublishYear: 1965,
        ),
      ];

      await cache.writeDiscoverCache('fiction', books);
      final restored = await cache.readDiscoverCache('fiction');

      expect(restored, isNotNull);
      expect(restored!.items, hasLength(1));
      expect(restored.items.first.workId, 'OL45804W');
      expect(restored.items.first.title, 'Dune');
    });

    test('wipes cache and returns null on schemaVersion mismatch', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'readly_discover_v1_fiction': jsonEncode(<String, dynamic>{
          'schemaVersion': 999,
          'cachedAt': DateTime.now().toUtc().toIso8601String(),
          'subject': 'fiction',
          'items': <dynamic>[],
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final cache = LocalCacheService(prefs);

      final result = await cache.readDiscoverCache('fiction');
      expect(result, isNull);
      expect(prefs.getString('readly_discover_v1_fiction'), isNull);
    });

    test('recovers safely and wipes corrupt JSON', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'readly_discover_v1_fiction': '{corrupt-json',
      });
      final prefs = await SharedPreferences.getInstance();
      final cache = LocalCacheService(prefs);

      final result = await cache.readDiscoverCache('fiction');
      expect(result, isNull);
      expect(prefs.getString('readly_discover_v1_fiction'), isNull);
    });
  });
}
