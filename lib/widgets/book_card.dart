import 'package:flutter/material.dart';
import 'package:readly/config/app_theme.dart';
import 'package:readly/models/book_models.dart';
import 'package:readly/widgets/book_cover_image.dart';

/// Responsive book summary card matching Figma's `BookCard` component.
class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.onTap,
    this.subtitleBadge,
    this.trailing,
  });

  final BookSummary book;
  final VoidCallback onTap;
  final String? subtitleBadge;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final rating = book.openLibraryRating;
    final year = book.firstPublishYear;
    final metaParts = <String>[
      if (rating != null) '★ ${rating.toStringAsFixed(1)}',
      if (year != null) '$year',
    ];

    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              BookCoverImage(
                workId: book.workId,
                title: book.title,
                coverId: book.coverId,
                width: 60,
                height: 88,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      book.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      book.displayAuthors,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    if (subtitleBadge != null) ...<Widget>[
                      const SizedBox(height: 5),
                      Text(
                        subtitleBadge!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.primary,
                        ),
                      ),
                    ] else if (metaParts.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 5),
                      Text(
                        metaParts.join('  ·  '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: rating != null
                              ? AppTheme.starGold
                              : AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: 4),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
