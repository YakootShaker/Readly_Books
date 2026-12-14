import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/models/user_models.dart';
import 'package:readly/providers/auth_provider.dart';
import 'package:readly/providers/book_detail_provider.dart';
import 'package:readly/providers/shelves_provider.dart';
import 'package:readly/screens/book_club_chat_tab.dart';
import 'package:readly/services/firestore_service.dart';
import 'package:readly/services/open_library_service.dart';
import 'package:readly/widgets/async_state_view.dart';
import 'package:readly/widgets/book_cover_image.dart';
import 'package:readly/widgets/offline_banner.dart';
import 'package:readly/widgets/review_tile.dart';
import 'package:readly/widgets/star_rating_bar.dart';

/// Book details, shelf selector, community ratings & reviews, and gated chat tab.
class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({
    super.key,
    required this.summary,
  });

  final BookSummary summary;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<BookDetailProvider>(
      create: (ctx) => BookDetailProvider(
        openLibraryService: ctx.read<OpenLibraryService>(),
        firestoreService: ctx.read<FirestoreService>(),
      )..load(summary),
      child: _BookDetailView(summary: summary),
    );
  }
}

class _BookDetailView extends StatelessWidget {
  const _BookDetailView({required this.summary});

  final BookSummary summary;

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.kEnableBookClubChat) {
      return Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          leadingWidth: 96,
          leading: TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back'),
            style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
          ),
        ),
        body: SafeArea(
          child: _DetailsAndReviewsTab(summary: summary),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          leadingWidth: 96,
          leading: TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back'),
            style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
          ),
          bottom: const TabBar(
            labelColor: AppTheme.primary,
            unselectedLabelColor: AppTheme.textSecondary,
            indicatorColor: AppTheme.primary,
            tabs: <Widget>[
              Tab(text: 'Details & Reviews'),
              Tab(text: 'Book Club Chat'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: <Widget>[
              _DetailsAndReviewsTab(summary: summary),
              BookClubChatTab(workId: summary.workId),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailsAndReviewsTab extends StatefulWidget {
  const _DetailsAndReviewsTab({required this.summary});

  final BookSummary summary;

  @override
  State<_DetailsAndReviewsTab> createState() => _DetailsAndReviewsTabState();
}

class _DetailsAndReviewsTabState extends State<_DetailsAndReviewsTab> {
  final _commentController = TextEditingController();
  int _selectedRating = 5;
  bool _hydratedOwnReview = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final detailProvider = context.watch<BookDetailProvider>();
    final shelves = context.watch<ShelvesProvider>();
    final auth = context.watch<AuthProvider>();

    final uid = auth.user?.uid;
    final currentShelf = shelves.statusForWork(widget.summary.workId);
    final ownReview = detailProvider.reviewForUser(uid);

    if (!_hydratedOwnReview && ownReview != null) {
      _hydratedOwnReview = true;
      _selectedRating = ownReview.rating;
      _commentController.text = ownReview.comment;
    }

    final avg = detailProvider.averageRating;
    final count = detailProvider.reviewCount;
    final ratingSummary = avg == null
        ? 'No ratings yet'
        : '★ ${avg.toStringAsFixed(1)}  ($count ${count == 1 ? 'rating' : 'ratings'})';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              BookCoverImage(
                workId: widget.summary.workId,
                title: widget.summary.title,
                coverId: widget.summary.coverId,
                width: 100,
                height: 150,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      widget.summary.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [
                        widget.summary.displayAuthors,
                        if (widget.summary.firstPublishYear != null)
                          '${widget.summary.firstPublishYear}',
                      ].join(' · '),
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ratingSummary,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: avg != null
                            ? AppTheme.starGold
                            : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: ShelfStatus.values.map((status) {
              final selected = currentShelf == status;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: status == ShelfStatus.finished ? 0 : 6,
                  ),
                  child: Material(
                    color: selected ? AppTheme.primary : AppTheme.surface,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: () async {
                        final wasSelected = currentShelf == status;
                        final ok = await shelves.toggleShelf(
                          widget.summary,
                          status,
                          fallbackUid: uid,
                        );
                        if (!context.mounted) return;
                        final messenger = ScaffoldMessenger.of(context);
                        messenger.hideCurrentSnackBar();
                        if (ok) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                wasSelected
                                    ? 'Removed from ${status.label}'
                                    : 'Saved to ${status.label}',
                              ),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        } else if (shelves.lastError != null) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(shelves.lastError!),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? AppTheme.primary : AppTheme.border,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          status.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text(
            'About',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          AsyncStateView<BookDetail>(
            state: detailProvider.detailState,
            onRetry: detailProvider.retryDetail,
            idleTitle: 'Loading synopsis...',
            idleSubtitle: '',
            dataBuilder: (context, detail) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  detail.displayDescription,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: AppTheme.textSecondary,
                  ),
                ),
                if (detail.subjects.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: detail.subjects
                        .map(
                          (subject) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppTheme.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              subject,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  ownReview == null ? 'Your review' : 'Edit your review',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                StarRatingBar(
                  rating: _selectedRating,
                  onChanged: (value) => setState(() => _selectedRating = value),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _commentController,
                  maxLength: 500,
                  maxLines: 3,
                  minLines: 1,
                  decoration: const InputDecoration(
                    hintText: 'Write something (max 500 chars)',
                    fillColor: AppTheme.background,
                  ),
                ),
                if (detailProvider.reviewError != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    detailProvider.reviewError!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.errorRed,
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: (uid == null || detailProvider.isSubmitting)
                        ? null
                        : () async {
                            final authorName = shelves.profile?.displayName ??
                                auth.user?.displayName ??
                                'Reader';
                            final ok = await detailProvider.submitReview(
                              uid: uid,
                              authorName: authorName,
                              rating: _selectedRating,
                              comment: _commentController.text,
                            );
                            if (ok && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Review saved'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                    child: detailProvider.isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            ownReview == null ? 'Save review' : 'Update review',
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (detailProvider.reviewsFromCache ||
              detailProvider.hasPendingWrites) ...<Widget>[
            OfflineBanner(
              message: detailProvider.hasPendingWrites
                  ? 'Saved offline — syncing review when connected.'
                  : 'Showing cached community reviews.',
            ),
            const SizedBox(height: 10),
          ],
          const Text(
            'Community reviews',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (detailProvider.reviews.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'No community reviews yet. Be the first to rate this book!',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: detailProvider.reviews.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final review = detailProvider.reviews[index];
                final isOwn = uid != null && review.uid == uid;
                return ReviewTile(
                  review: review,
                  isOwnReview: isOwn,
                  hasPendingWrites: detailProvider.hasPendingWrites,
                  onDelete: isOwn
                      ? () => detailProvider.deleteOwnReview(uid)
                      : null,
                );
              },
            ),
        ],
      ),
    );
  }
}
