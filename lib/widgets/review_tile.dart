import 'package:flutter/material.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/user_models.dart';

/// Community review card matching Figma's review list items.
class ReviewTile extends StatelessWidget {
  const ReviewTile({
    super.key,
    required this.review,
    required this.isOwnReview,
    this.hasPendingWrites = false,
    this.onDelete,
  });

  final UserReview review;
  final bool isOwnReview;
  final bool hasPendingWrites;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  isOwnReview ? '${review.authorName} (You)' : review.authorName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              Text(
                '★ ${review.rating}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.starGold,
                ),
              ),
              if (isOwnReview && onDelete != null) ...<Widget>[
                const SizedBox(width: 4),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  color: AppTheme.textSecondary,
                  tooltip: 'Delete review',
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(4),
                ),
              ],
            ],
          ),
          if (review.comment.trim().isNotEmpty) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              review.comment.trim(),
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
          if (hasPendingWrites && isOwnReview) ...<Widget>[
            const SizedBox(height: 4),
            const Text(
              'Syncing...',
              style: TextStyle(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
