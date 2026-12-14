/// Categorized failure reasons across network, cache, and Firestore layers.
enum FailureKind {
  offline,
  timeout,
  rateLimited,
  server,
  malformed,
  empty,
  firestore,
}

/// Structured error value surfaced to UI state views and banners.
class AppFailure {
  const AppFailure({
    required this.kind,
    required this.message,
    this.code,
  });

  final FailureKind kind;
  final String message;
  final String? code;

  String get title {
    switch (kind) {
      case FailureKind.offline:
        return 'You appear to be offline';
      case FailureKind.timeout:
        return 'Request timed out';
      case FailureKind.rateLimited:
        return 'Too many requests';
      case FailureKind.server:
        return 'Can’t reach the server';
      case FailureKind.malformed:
        return 'Unexpected response';
      case FailureKind.empty:
        return 'Nothing found';
      case FailureKind.firestore:
        return 'Sync issue';
    }
  }
}

/// Lifecycle states for asynchronous data in the UI.
enum AsyncStatus {
  idle,
  loading,
  data,
  error,
}

/// Immutable async UI state container supporting stale-cache fallback.
class AsyncState<T> {
  const AsyncState._({
    required this.status,
    this.data,
    this.failure,
    this.isStaleCache = false,
    this.isRefreshing = false,
  });

  const AsyncState.idle() : this._(status: AsyncStatus.idle);

  const AsyncState.loading({T? previousData})
      : this._(
          status: AsyncStatus.loading,
          data: previousData,
        );

  const AsyncState.data(
    T data, {
    bool isStaleCache = false,
    bool isRefreshing = false,
    AppFailure? failure,
  }) : this._(
          status: AsyncStatus.data,
          data: data,
          failure: failure,
          isStaleCache: isStaleCache,
          isRefreshing: isRefreshing,
        );

  const AsyncState.error(
    AppFailure failure, {
    T? cachedData,
  }) : this._(
          status: cachedData != null ? AsyncStatus.data : AsyncStatus.error,
          data: cachedData,
          failure: failure,
          isStaleCache: cachedData != null,
        );

  final AsyncStatus status;
  final T? data;
  final AppFailure? failure;
  final bool isStaleCache;
  final bool isRefreshing;

  bool get hasData => data != null;
}
