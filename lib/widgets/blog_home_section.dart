import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/blog_post.dart';
import '../screens/blog_detail_screen.dart';
import '../screens/blogs_screen.dart';
import '../services/api_service.dart';
import '../services/blog_service.dart';
import 'blog_card.dart';

/// Home-screen teaser: the latest few posts as a sideways strip, with "See all".
/// It stays out of the way: nothing is shown while loading, or if the website has
/// no posts or cannot be reached.
class BlogHomeSection extends StatefulWidget {
  const BlogHomeSection({super.key});

  @override
  State<BlogHomeSection> createState() => _BlogHomeSectionState();
}

class _BlogHomeSectionState extends State<BlogHomeSection> {
  static const _count = 5;
  List<BlogSummary> _posts = const [];
  String? _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.locale.languageCode;
    if (lang != _lang) {
      _lang = lang;
      _load(lang);
    }
  }

  Future<void> _load(String lang) async {
    try {
      final all = await BlogService(context.read<ApiService>()).posts(lang: lang);
      if (mounted && _lang == lang) setState(() => _posts = all.take(_count).toList());
    } catch (_) {
      // Optional section: hide quietly.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_posts.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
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
          const SizedBox(height: 8),
          SizedBox(
            height: 244,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              itemCount: _posts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(
                width: 240,
                child: BlogCard(
                  post: _posts[i],
                  compact: true,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BlogDetailScreen(summary: _posts[i]))),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
