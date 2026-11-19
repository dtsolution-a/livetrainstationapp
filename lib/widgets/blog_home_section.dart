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

/// Home-screen highlight: the latest posts as a slider that moves on every 3 seconds when nobody is
/// swiping (it stops while a finger is on it), with dots and "See all". It stays out of the way: nothing is shown while loading,
/// or if the website has no posts or cannot be reached.
class BlogHomeSection extends StatefulWidget {
  const BlogHomeSection({super.key});

  @override
  State<BlogHomeSection> createState() => _BlogHomeSectionState();
}

class _BlogHomeSectionState extends State<BlogHomeSection> {
  static const _count = 6;
  static const _every = Duration(seconds: 3);

  final PageController _page = PageController(viewportFraction: 0.88);
  List<BlogSummary> _posts = const [];
  String? _lang;
  int _index = 0;
  Timer? _auto;
  Timer? _resume;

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
        setState(() {
          _posts = all.take(_count).toList();
          _index = 0;
        });
        _startAuto();
      }
    } catch (_) {
      // Optional section: hide quietly.
    }
  }

  void _startAuto() {
    _auto?.cancel();
    if (_posts.length < 2) return;
    _auto = Timer.periodic(_every, (_) {
      if (!mounted || !_page.hasClients) return;
      _page.animateToPage((_index + 1) % _posts.length, duration: const Duration(milliseconds: 550), curve: Curves.easeInOutCubic);
    });
  }

  /// A finger is on the carousel: stop sliding.
  void _pause() {
    _auto?.cancel();
    _resume?.cancel();
  }

  /// Finger lifted: if nobody touches it again, it slides on after another 3 s.
  void _resumeSoon() {
    _resume?.cancel();
    _resume = Timer(_every, _startAuto);
  }

  @override
  Widget build(BuildContext context) {
    if (_posts.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 0),
            child: Row(
              children: [
                Expanded(child: Text('blogs_section_title'.tr(), style: theme.textTheme.titleLarge)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BlogsScreen())),
                  child: Text('blogs_see_all'.tr()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 244,
            child: Listener(
              onPointerDown: (_) => _pause(),
              onPointerUp: (_) => _resumeSoon(),
              onPointerCancel: (_) => _resumeSoon(),
              child: PageView.builder(
                controller: _page,
                itemCount: _posts.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: BlogCard(
                    post: _posts[i],
                    compact: true,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BlogDetailScreen(summary: _posts[i]))),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_posts.length, (i) {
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
      ),
    );
  }
}
