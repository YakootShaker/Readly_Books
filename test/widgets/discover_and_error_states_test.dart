import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/async_state.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/providers/discover_provider.dart';
import 'package:readly/services/local_cache_service.dart';
import 'package:readly/services/open_library_service.dart';
import 'package:readly/widgets/async_state_view.dart';
import 'package:readly/widgets/book_card.dart';
import 'package:readly/widgets/offline_banner.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AsyncStateView', () {
    testWidgets('renders loading, empty, timeout, offline and fires Retry',
        (tester) async {
      var retryCount = 0;

      // Loading
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AsyncStateView<List<BookSummary>>(
              state: const AsyncState<List<BookSummary>>.loading(),
              dataBuilder: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Empty
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AsyncStateView<List<BookSummary>>(
              state: const AsyncState<List<BookSummary>>.error(
                AppFailure(
                  kind: FailureKind.empty,
                  message: 'No books found for "xyzzy".',
                ),
              ),
              dataBuilder: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No books found'), findsOneWidget);

      // Timeout + Retry
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AsyncStateView<List<BookSummary>>(
              state: const AsyncState<List<BookSummary>>.error(
                AppFailure(
                  kind: FailureKind.timeout,
                  message: 'Timed out.',
                ),
              ),
              onRetry: () => retryCount++,
              dataBuilder: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Request timed out'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retryCount, 1);

      // Offline + Retry
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AsyncStateView<List<BookSummary>>(
              state: const AsyncState<List<BookSummary>>.error(
                AppFailure(
                  kind: FailureKind.offline,
                  message: 'Check your connection.',
                ),
              ),
              onRetry: () => retryCount++,
              dataBuilder: (_, _) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('You appear to be offline'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retryCount, 2);
    });
  });

  group('Cached Discover + OfflineBanner', () {
    testWidgets(
        'keeps cached books visible when offline and Retry fails, with zero overflow at 320x568 and 640x360',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final cache = LocalCacheService(prefs);
      await cache.writeDiscoverCache('fiction', const <BookSummary>[
        BookSummary(
          workId: 'OL45804W',
          title: 'Dune',
          authors: <String>['Frank Herbert'],
          firstPublishYear: 1965,
        ),
      ]);

      final offlineClient = MockClient((_) async {
        throw const SocketException('Offline');
      });
      final provider = DiscoverProvider(
        openLibraryService: OpenLibraryService(client: offlineClient),
        cacheService: cache,
      );
      await provider.loadDiscover();

      Future<void> pumpAtSize(Size size) async {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          ChangeNotifierProvider<DiscoverProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: Consumer<DiscoverProvider>(
                  builder: (context, discover, _) {
                    final state = discover.discoverState;
                    return Column(
                      children: <Widget>[
                        if (state.isStaleCache)
                          OfflineBanner(
                            onRetry: () =>
                                discover.loadDiscover(forceRefresh: true),
                          ),
                        Expanded(
                          child: AsyncStateView<List<BookSummary>>(
                            state: state,
                            onRetry: () =>
                                discover.loadDiscover(forceRefresh: true),
                            dataBuilder: (_, books) => ListView(
                              children: books
                                  .map(
                                    (b) => BookCard(
                                      book: b,
                                      onTap: () {},
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await pumpAtSize(const Size(320, 568));
      expect(find.text('Dune'), findsAtLeastNWidgets(1));
      expect(find.byType(OfflineBanner), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('Dune'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      await pumpAtSize(const Size(640, 360));
      expect(find.text('Dune'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);

      await tester.binding.setSurfaceSize(null);
    });
  });
}
