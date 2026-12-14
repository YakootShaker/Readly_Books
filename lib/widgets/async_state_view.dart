import 'package:flutter/material.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/async_state.dart';

/// Reusable animated switcher for `idle`, `loading`, `error`, `empty`, and `data`.
class AsyncStateView<T> extends StatelessWidget {
  const AsyncStateView({
    super.key,
    required this.state,
    required this.dataBuilder,
    this.onRetry,
    this.idleTitle = 'Search for a book',
    this.idleSubtitle = 'Type at least 2 characters to search Open Library.',
    this.emptyTitle = 'No books found',
    this.emptySubtitle = 'Try another title, author, or keyword.',
  });

  final AsyncState<T> state;
  final Widget Function(BuildContext context, T data) dataBuilder;
  final VoidCallback? onRetry;
  final String idleTitle;
  final String idleSubtitle;
  final String emptyTitle;
  final String emptySubtitle;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: _buildChild(context),
    );
  }

  Widget _buildChild(BuildContext context) {
    switch (state.status) {
      case AsyncStatus.idle:
        return _MessageView(
          key: const ValueKey<String>('idle'),
          icon: Icons.search_rounded,
          title: idleTitle,
          subtitle: idleSubtitle,
        );
      case AsyncStatus.loading:
        return const Center(
          key: ValueKey<String>('loading'),
          child: Padding(
            padding: EdgeInsets.all(24),
            child: CircularProgressIndicator(),
          ),
        );
      case AsyncStatus.error:
        final failure = state.failure;
        if (failure?.kind == FailureKind.empty) {
          return _MessageView(
            key: const ValueKey<String>('empty'),
            icon: Icons.menu_book_outlined,
            title: emptyTitle,
            subtitle: failure?.message ?? emptySubtitle,
          );
        }
        return _MessageView(
          key: ValueKey<String>('error_${failure?.kind.name ?? 'unknown'}'),
          icon: _iconForFailure(failure?.kind),
          title: failure?.title ?? 'Something went wrong',
          subtitle: failure?.message ?? 'Check your connection and try again.',
          onRetry: onRetry,
        );
      case AsyncStatus.data:
        final data = state.data;
        if (data == null) {
          return _MessageView(
            key: const ValueKey<String>('empty_null'),
            icon: Icons.menu_book_outlined,
            title: emptyTitle,
            subtitle: emptySubtitle,
          );
        }
        return KeyedSubtree(
          key: const ValueKey<String>('data'),
          child: dataBuilder(context, data),
        );
    }
  }

  IconData _iconForFailure(FailureKind? kind) {
    switch (kind) {
      case FailureKind.offline:
        return Icons.wifi_off_rounded;
      case FailureKind.timeout:
        return Icons.hourglass_bottom_rounded;
      case FailureKind.rateLimited:
        return Icons.speed_rounded;
      case FailureKind.malformed:
      case FailureKind.server:
      case FailureKind.firestore:
        return Icons.cloud_off_rounded;
      case FailureKind.empty:
      case null:
        return Icons.info_outline_rounded;
    }
  }
}

class _MessageView extends StatelessWidget {
  const _MessageView({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 38, color: AppTheme.textSecondary),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            if (onRetry != null) ...<Widget>[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: onRetry,
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
