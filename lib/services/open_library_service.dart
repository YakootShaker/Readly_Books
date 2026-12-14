import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:readly/config/app_config.dart';
import 'package:readly/models/async_state.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/services/app_logger.dart';

/// Exception thrown by [OpenLibraryService] carrying a categorized [AppFailure].
class OpenLibraryException implements Exception {
  const OpenLibraryException(this.failure);

  final AppFailure failure;

  @override
  String toString() =>
      'OpenLibraryException(${failure.kind}: ${failure.message})';
}

/// Keyless Open Library REST API client with injectable [http.Client] for testing.
class OpenLibraryService {
  OpenLibraryService({
    http.Client? client,
    AppLogger logger = const AppLogger(),
    this.isTimeoutSimulated,
  })  : _client = client ?? http.Client(),
        _logger = logger;

  final http.Client _client;
  final AppLogger _logger;
  final bool Function()? isTimeoutSimulated;

  Future<List<BookSummary>> fetchSubjectBooks(String subject) async {
    final uri = Uri.parse(
      '${AppConfig.kOpenLibraryBaseUrl}/subjects/${Uri.encodeComponent(subject)}.json'
      '?limit=${AppConfig.kDiscoverPageSize}',
    );
    final json = await _getJson(uri, action: 'fetchSubjectBooks');
    final rawWorks = json['works'];
    if (rawWorks is! List) {
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.malformed,
          message: 'Unexpected response format from Open Library.',
        ),
      );
    }

    final books = <BookSummary>[];
    for (final item in rawWorks) {
      if (item is Map) {
        try {
          books.add(
            BookSummary.fromSubjectJson(Map<String, dynamic>.from(item)),
          );
        } on FormatException {
          // Skip rows with malformed Work IDs rather than failing the whole feed.
        }
      }
    }
    if (books.isEmpty) {
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.empty,
          message: 'No books available for this subject right now.',
        ),
      );
    }
    return books;
  }

  Future<List<BookSummary>> searchBooks(String query) async {
    final trimmed = query.trim();
    final uri = Uri.parse(
      '${AppConfig.kOpenLibraryBaseUrl}/search.json'
      '?q=${Uri.encodeQueryComponent(trimmed)}'
      '&fields=key,title,author_name,first_publish_year,cover_i,edition_count,ratings_average'
      '&limit=${AppConfig.kDiscoverPageSize}',
    );
    final json = await _getJson(uri, action: 'searchBooks');
    final rawDocs = json['docs'];
    if (rawDocs is! List) {
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.malformed,
          message: 'Unexpected search response format from Open Library.',
        ),
      );
    }

    final books = <BookSummary>[];
    for (final item in rawDocs) {
      if (item is Map) {
        try {
          books.add(
            BookSummary.fromSearchJson(Map<String, dynamic>.from(item)),
          );
        } on FormatException {
          // Skip malformed Work IDs.
        }
      }
    }
    if (books.isEmpty) {
      throw OpenLibraryException(
        AppFailure(
          kind: FailureKind.empty,
          message: 'No books found for "$trimmed".',
        ),
      );
    }
    return books;
  }

  Future<BookDetail> fetchWorkDetail(BookSummary summary) async {
    final uri = Uri.parse(
      '${AppConfig.kOpenLibraryBaseUrl}/works/${summary.workId}.json',
    );
    final json = await _getJson(uri, action: 'fetchWorkDetail');
    return BookDetail.fromWorkJson(json, summary);
  }

  Future<Map<String, dynamic>> _getJson(
    Uri uri, {
    required String action,
  }) async {
    final sw = Stopwatch()..start();
    try {
      if (isTimeoutSimulated?.call() == true) {
        throw TimeoutException(
          'Simulated timeout enabled in Profile debug settings',
          AppConfig.kHttpTimeout,
        );
      }

      final response = await _client.get(
        uri,
        headers: const <String, String>{
          'User-Agent': AppConfig.kOpenLibraryUserAgent,
          'Accept': 'application/json',
        },
      ).timeout(AppConfig.kHttpTimeout);

      sw.stop();
      _logger.logApi(
        action: action,
        uri: uri,
        statusCode: response.statusCode,
        latencyMs: sw.elapsedMilliseconds,
      );

      if (response.statusCode == 429) {
        throw const OpenLibraryException(
          AppFailure(
            kind: FailureKind.rateLimited,
            message: 'Open Library is busy. Please wait a moment and retry.',
            code: '429',
          ),
        );
      }
      if (response.statusCode == 422) {
        throw const OpenLibraryException(
          AppFailure(
            kind: FailureKind.empty,
            message:
                'Please enter a more specific search term (common words like "the" are not supported).',
            code: '422',
          ),
        );
      }
      if (response.statusCode >= 400) {
        throw OpenLibraryException(
          AppFailure(
            kind: FailureKind.server,
            message: 'Server returned an error (${response.statusCode}).',
            code: '${response.statusCode}',
          ),
        );
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Expected a JSON object');
      }
      return decoded;
    } on OpenLibraryException {
      rethrow;
    } on TimeoutException catch (e) {
      sw.stop();
      _logger.logApi(
        action: action,
        uri: uri,
        latencyMs: sw.elapsedMilliseconds,
        error: 'timeout: $e',
      );
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.timeout,
          message: 'The request took too long. Check your connection and retry.',
          code: 'timeout',
        ),
      );
    } on SocketException catch (e) {
      sw.stop();
      _logger.logApi(
        action: action,
        uri: uri,
        latencyMs: sw.elapsedMilliseconds,
        error: 'socket: $e',
      );
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.offline,
          message: 'Check your internet connection and try again.',
          code: 'offline',
        ),
      );
    } on http.ClientException catch (e) {
      sw.stop();
      _logger.logApi(
        action: action,
        uri: uri,
        latencyMs: sw.elapsedMilliseconds,
        error: 'client_exception: $e',
      );
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.offline,
          message: 'Check your internet connection and try again.',
          code: 'client_exception',
        ),
      );
    } on FormatException catch (e) {
      sw.stop();
      _logger.logApi(
        action: action,
        uri: uri,
        latencyMs: sw.elapsedMilliseconds,
        error: 'malformed: $e',
      );
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.malformed,
          message: 'Received an unexpected response from Open Library.',
          code: 'malformed',
        ),
      );
    } on TypeError catch (e) {
      sw.stop();
      _logger.logApi(
        action: action,
        uri: uri,
        latencyMs: sw.elapsedMilliseconds,
        error: 'type_error: $e',
      );
      throw const OpenLibraryException(
        AppFailure(
          kind: FailureKind.malformed,
          message: 'Received an unexpected response from Open Library.',
          code: 'type_error',
        ),
      );
    }
  }
}
