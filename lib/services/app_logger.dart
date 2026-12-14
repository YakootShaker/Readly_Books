import 'package:flutter/foundation.dart';

/// Structured key-value logger for API calls, Firestore ops, and uncaught errors.
class AppLogger {
  const AppLogger();

  void logApi({
    required String action,
    required Uri uri,
    int? statusCode,
    int? latencyMs,
    String? error,
  }) {
    final ts = DateTime.now().toUtc().toIso8601String();
    debugPrint(
      '[Readly][API] ts=$ts action=$action uri=$uri '
      'status=${statusCode ?? '-'} latencyMs=${latencyMs ?? '-'} '
      'error=${error ?? '-'}',
    );
  }

  void logFirestore({
    required String action,
    required String path,
    String? code,
    bool? isFromCache,
    bool? hasPendingWrites,
    String? error,
  }) {
    final ts = DateTime.now().toUtc().toIso8601String();
    debugPrint(
      '[Readly][Firestore] ts=$ts action=$action path=$path '
      'code=${code ?? '-'} isFromCache=${isFromCache ?? '-'} '
      'hasPendingWrites=${hasPendingWrites ?? '-'} error=${error ?? '-'}',
    );
  }

  void logCache({
    required String action,
    required String key,
    String? detail,
  }) {
    final ts = DateTime.now().toUtc().toIso8601String();
    debugPrint(
      '[Readly][Cache] ts=$ts action=$action key=$key detail=${detail ?? '-'}',
    );
  }

  void logUncaught(Object error, StackTrace stack) {
    final ts = DateTime.now().toUtc().toIso8601String();
    debugPrint('[Readly][Uncaught] ts=$ts error=$error\n$stack');
  }
}
