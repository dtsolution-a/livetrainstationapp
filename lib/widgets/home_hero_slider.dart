import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/blog_post.dart';
import '../screens/blog_detail_screen.dart';
import '../screens/blogs_screen.dart';
import '../services/api_service.dart';
import '../services/blog_service.dart';
import '../theme/app_theme.dart';
import 'blog_card.dart';

/// The top of the home screen: ONE slider. Slide 1 is the welcome card (greeting, name, cartoon,
/// "open app over lock screen"); the slides after it highlight the latest blog posts. When nobody
/// is swiping it moves on by itself every 3 seconds; a finger on it stops it, and it carries on
/// 3 seconds after the finger is lifted. Without any posts (loading / offline) it is just the welcome card.
class HomeHeroSlider extends StatefulWidget {
  final String greeting;
  final String name;
  final bool overLock;
  final ValueChanged<bool> onOverLock;
  final VoidCallback onProfile;

  const HomeHeroSlider({
    super.key,
    required this.greeting,
    required this.name,
    required this.overLock,
    required this.onOverLock,
    required this.onProfile,
  });

  @override
  State<HomeHeroSlider> createState() => _HomeHeroSliderState();
}

class _HomeHeroSliderState extends State<HomeHeroSlider> {
  static const _height = 172.0;
  static const _maxPosts = 5;
  static const _every = Duration(seconds: 3);

  final PageController _page = PageController();
  List<BlogSummary> _posts = const [];
  String? _lang;
  int _index = 0;
  Timer? _auto;
  Timer? _resume;

  int get _count => 1 + _posts.length;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.locale.languageCode;
    if (lang != _lang) {
      _lang = lang;
      _load(lang);
    }
  }

  @override
  void dispose() {
    _auto?.cancel();
    _resume?.cancel();
    _page.dispose();
    super.dispose();
  }

  Future<void> _load(String lang) async {
    try {
      final all = await BlogService(context.read<ApiService>()).posts(lang: lang);
      if (mounted && _lang == lang) {
        setState(() => _posts = all.take(_maxPosts).toList());
        _startAuto();
      }
    } catch (_) {
      // Optional: without posts the welcome card simply stays on its own.
    }
  }

  void _startAuto() {
    _auto?.cancel();
    if (_count < 2) return;
    _auto = Timer.periodic(_every, (_) {
      if (!mounted || !_page.hasClients) return;
      _page.animateToPage((_index + 1) % _count, duration: const Duration(milliseconds: 500), curve: Curves.easeInOutCubic);
    });
  }

  void _pause() {
    _auto?.cancel();
    _resume?.cancel();
  }

  void _resumeSoon() {
    _resume?.cancel();
    _resume = Timer(_every, _startAuto);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        SizedBox(
          height: _height,
          child: Listener(
            onPointerDown: (_) => _pause(),
            onPointerUp: (_) => _resumeSoon(),
            onPointerCancel: (_) => _resumeSoon(),
            child: PageView.builder(
              controller: _page,
              itemCount: _count,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: i == 0 ? _welcome(theme) : _blog(theme, _posts[i - 1]),
              ),
            ),
          ),
        ),
        if (_count > 1) ...[
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_count, (i) {
              final on = i == _index;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: on ? 20 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: on ? theme.colorScheme.primary : AppTheme.borderColor(context),
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  // ── slide 1: welcome ───────────────────────────────────────────────
  Widget _welcome(ThemeData theme) {
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor(context)),
        gradient: LinearGradient(
          colors: isDark
              ? [theme.cardColor, theme.colorScheme.primary.withValues(alpha: 0.10)]
              : [AppTheme.mint.withValues(alpha: 0.5), theme.cardColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 11,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 0, 14),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.greeting,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.displayMedium?.copyWith(height: 1.15),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.screen_lock_portrait_rounded, size: 15, color: theme.colorScheme.primary),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'show_over_lock_screen'.tr(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                              height: 1.15,
                            ),
                          ),
                        ),
                        Transform.scale(
                          scale: 0.7,
                          child: Switch(
                            value: widget.overLock,
                            onChanged: widget.onOverLock,
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 9,
            child: GestureDetector(
              onTap: widget.onProfile,
              behavior: HitTestBehavior.opaque,
              child: Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4, top: 6),
                  child: Image.asset(
                    'assets/images/asw.png',
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomRight,
                    cacheHeight: 440, // the file is large; decode it small
                    errorBuilder: (_, _, _) => Icon(Icons.train_rounded, size: 72, color: theme.colorScheme.primary),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── slides 2..: a blog post, cover behind the title ────────────────
  Widget _blog(ThemeData theme, BlogSummary post) {
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BlogDetailScreen(summary: post))),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            BlogCover(url: post.coverImage, height: _height),
            // darken the lower part so the title is readable on any picture
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0x14000000), Color(0xCC000000)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 14,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      BlogTagChip(post.tag),
                      if (post.readMinutes > 0 || post.readTime.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        const Icon(Icons.schedule_rounded, size: 13, color: Colors.white70),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            blogReadTime(post),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    post.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(color: Colors.white, fontWeight: FontWeight.w800, height: 1.25),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BlogsScreen())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('blogs_see_all'.tr(), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 2),
                      const Icon(Icons.chevron_right_rounded, size: 14, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
