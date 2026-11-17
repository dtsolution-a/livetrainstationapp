import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/blog_post.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';

/// "12 Nov 2026" in the app's language (month name from the translations).
String blogDate(DateTime? d) => d == null ? '' : '${L10n.dayMonth(d)} ${d.year}';

Color _tagColor(String tag) {
  switch (tag) {
    case 'Tips':
      return const Color(0xFF2563EB);
    case 'Guide':
      return const Color(0xFF7C3AED);
    case 'Travel':
      return const Color(0xFF16A34A);
    case 'Reference':
      return const Color(0xFFEA580C);
    case 'News':
      return const Color(0xFFE11D48);
    default:
      return AppTheme.statusNeutral;
  }
}

/// Small coloured label with the post's tag.
class BlogTagChip extends StatelessWidget {
  final String tag;
  const BlogTagChip(this.tag, {super.key});

  @override
  Widget build(BuildContext context) {
    if (tag.isEmpty) return const SizedBox.shrink();
    final c = _tagColor(tag);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(tag, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: c)),
    );
  }
}

/// Cover image, or a soft placeholder when the post has none (or it fails to load).
class BlogCover extends StatelessWidget {
  final String url;
  final double height;
  final BorderRadius radius;

  const BlogCover({super.key, required this.url, required this.height, this.radius = BorderRadius.zero});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final placeholder = Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primary.withValues(alpha: 0.25), primary.withValues(alpha: 0.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(Icons.menu_book_rounded, size: height * 0.38, color: primary.withValues(alpha: 0.45)),
    );
    return ClipRRect(
      borderRadius: radius,
      child: url.isEmpty
          ? placeholder
          : Image.network(
              url,
              height: height,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
              // Until the first frame is decoded show the placeholder instead of a blank box.
              frameBuilder: (_, child, frame, wasSync) => (wasSync || frame != null) ? child : placeholder,
            ),
    );
  }
}

/// A post as a card. [compact] is the narrower version used in the Home carousel.
class BlogCard extends StatelessWidget {
  final BlogSummary post;
  final VoidCallback onTap;
  final bool compact;

  const BlogCard({super.key, required this.post, required this.onTap, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              BlogCover(
                url: post.coverImage,
                height: compact ? 110 : 160,
                radius: const BorderRadius.vertical(top: Radius.circular(18)),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(14, compact ? 10 : 14, 14, compact ? 12 : 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        BlogTagChip(post.tag),
                        if (post.readMinutes > 0 || post.readTime.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Icon(Icons.schedule_rounded, size: 13, color: muted),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(blogReadTime(post),
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      post.title,
                      maxLines: compact ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.25),
                    ),
                    if (!compact && post.excerpt.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(post.excerpt, maxLines: 3, overflow: TextOverflow.ellipsis, style: theme.textTheme.bodyMedium),
                    ],
                    if (!compact && post.date != null) ...[
                      const SizedBox(height: 10),
                      Text(blogDate(post.date), style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "5 min read" in the app's language (falls back to the server's English label).
String blogReadTime(BlogSummary p) =>
    p.readMinutes > 0 ? 'blogs_min_read'.tr(args: ['${p.readMinutes}']) : p.readTime;
