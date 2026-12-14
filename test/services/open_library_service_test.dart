import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/models/async_state.dart';
import 'package:readly/services/open_library_service.dart';

void main() {
  group('OpenLibraryService', () {
    test('sends User-Agent and fields query parameter on searchBooks', () async {
      late http.Request capturedRequest;
      final client = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode(<String, dynamic>{
            'docs': <Map<String, dynamic>>[
              <String, dynamic>{
                'key': '/works/OL45804W',
                'title': 'Dune',
                'author_name': <String>['Frank Herbert'],
                'cover_i': 554433,
                'first_publish_year': 1965,
                'ratings_average': 4.4,
              },
            ],
          }),
          200,
        );
      });

      final service = OpenLibraryService(client: client);
      final results = await service.searchBooks('dune');

      expect(
        capturedRequest.headers['User-Agent'],
        AppConfig.kOpenLibraryUserAgent,
      );
      expect(
        capturedRequest.url.queryParameters['fields'],
        contains('ratings_average'),
      );
      expect(results, hasLength(1));
      expect(results.first.workId, 'OL45804W');
    });

    test('maps empty docs array to FailureKind.empty', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode(<String, dynamic>{'docs': <dynamic>[]}),
          200,
        ),
      );
      final service = OpenLibraryService(client: client);

      await expectLater(
        service.searchBooks('xyzzy'),
        throwsA(
          isA<OpenLibraryException>().having(
            (e) => e.failure.kind,
            'kind',
            FailureKind.empty,
          ),
        ),
      );
    });

    test('maps SocketException to FailureKind.offline', () async {
      final client = MockClient((_) async {
        throw const SocketException('No route to host');
      });
      final service = OpenLibraryService(client: client);

      await expectLater(
        service.fetchSubjectBooks('fiction'),
        throwsA(
          isA<OpenLibraryException>().having(
            (e) => e.failure.kind,
            'kind',
            FailureKind.offline,
          ),
        ),
      );
    });

    test('maps simulated timeout and TimeoutException to FailureKind.timeout',
        () async {
      final client = MockClient((_) async {
        throw TimeoutException('Timed out');
      });
      final service = OpenLibraryService(
        client: client,
        isTimeoutSimulated: () => true,
      );

      await expectLater(
        service.fetchSubjectBooks('fiction'),
        throwsA(
          isA<OpenLibraryException>().having(
            (e) => e.failure.kind,
            'kind',
            FailureKind.timeout,
          ),
        ),
      );
    });

    test('maps HTTP 429 to FailureKind.rateLimited and bad JSON to malformed',
        () async {
      final rateLimitedClient = MockClient(
        (_) async => http.Response('Too Many Requests', 429),
      );
      final rateLimitedService = OpenLibraryService(client: rateLimitedClient);

      await expectLater(
        rateLimitedService.fetchSubjectBooks('fiction'),
        throwsA(
          isA<OpenLibraryException>().having(
            (e) => e.failure.kind,
            'kind',
            FailureKind.rateLimited,
          ),
        ),
      );

      final corruptClient = MockClient(
        (_) async => http.Response('{not valid json', 200),
      );
      final corruptService = OpenLibraryService(client: corruptClient);

      await expectLater(
        corruptService.fetchSubjectBooks('fiction'),
        throwsA(
          isA<OpenLibraryException>().having(
            (e) => e.failure.kind,
            'kind',
            FailureKind.malformed,
          ),
        ),
      );
    });

    test('maps HTTP 422 stop-word query to FailureKind.empty', () async {
      final stopWordClient = MockClient(
        (_) async => http.Response('{"detail":[]}', 422),
      );
      final service = OpenLibraryService(client: stopWordClient);

      await expectLater(
        service.searchBooks('the'),
        throwsA(
          isA<OpenLibraryException>().having(
            (e) => e.failure.kind,
            'kind',
            FailureKind.empty,
          ),
        ),
      );
    });
  });
}
