import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:readly/config/app_config.dart';
import 'package:readly/config/app_theme.dart';

/// Cached book cover with Hero transition and deterministic fallback card.
class BookCoverImage extends StatelessWidget {
  const BookCoverImage({
    super.key,
    required this.workId,
    required this.title,
    this.coverId,
    this.width = 60,
    this.height = 88,
    this.borderRadius = 6,
  });

  final String workId;
  final String title;
  final int? coverId;
  final double width;
  final double height;
  final double borderRadius;

  String? get _coverUrl {
    final id = coverId;
    if (id == null || id <= 0) return null;
    return '${AppConfig.kOpenLibraryCoversBaseUrl}/$id-M.jpg?default=false';
  }

  @override
  Widget build(BuildContext context) {
    final url = _coverUrl;
    final fallback = _FallbackCover(
      workId: workId,
      title: title,
      width: width,
      height: height,
      borderRadius: borderRadius,
    );

    return Hero(
      tag: 'cover_$workId',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox(
          width: width,
          height: height,
          child: url == null
              ? fallback
              : CachedNetworkImage(
                  imageUrl: url,
                  width: width,
                  height: height,
                  fit: BoxFit.cover,
                  placeholder: (_, _) => Container(
                    color: AppTheme.primarySoft,
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                  errorWidget: (_, _, _) => fallback,
                ),
        ),
      ),
    );
  }
}

class _FallbackCover extends StatelessWidget {
  const _FallbackCover({
    required this.workId,
    required this.title,
    required this.width,
    required this.height,
    required this.borderRadius,
  });

  final String workId;
  final String title;
  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final bgColor = AppTheme.fallbackCoverColor(workId);
    final fontSize = width >= 90 ? 13.0 : 9.0;

    return Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: Text(
        title,
        textAlign: TextAlign.center,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
    );
  }
}
