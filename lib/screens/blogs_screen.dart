import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/blog_post.dart';
import '../services/api_service.dart';
import '../services/blog_service.dart';
import '../theme/app_theme.dart';
import '../widgets/blog_card.dart';
import 'blog_detail_screen.dart';

/// Every post published from the website's admin panel, with a tag filter.
class BlogsScreen extends StatefulWidget {
  const BlogsScreen({super.key});

  @override
  State<BlogsScreen> createState() => _BlogsScreenState();
}

class _BlogsScreenState extends State<BlogsScreen> {
  late final BlogService _svc = BlogService(context.read<ApiService>());
  List<BlogSummary>? _posts;
  String? _error;
  String? _tag; // null = all
  String? _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.locale.languageCode;
    if (lang != _lang) {
      _lang = lang;
      _tag = null;
      _load();
    }
  }

  Future<void> _load({bool refresh = false}) async {
    if (!refresh) setState(() => _error = null);
    try {
      final lang = _lang ?? 'en';
      final p = await _svc.posts(lang: lang, refresh: refresh);
      if (!mounted) return;
      setState(() {
        _posts = p;
        _error = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'err_generic'.tr());
    }
  }

  void _open(BlogSummary p) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BlogDetailScreen(summary: p)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final posts = _posts;
    return Scaffold(
      appBar: AppBar(title: Text('blogs_title'.tr())),
      body: SafeArea(child: _body(theme, posts)),
    );
  }

  Widget _body(ThemeData theme, List<BlogSummary>? posts) {
    if (posts == null && _error == null) return const Center(child: CircularProgressIndicator());
    if (posts == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_rounded, size: 46, color: AppTheme.mutedColor(context)),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: _load, child: Text('retry'.tr())),
            ],
          ),
        ),
      );
    }

    final tags = <String>[];
    for (final p in posts) {
      if (p.tag.isNotEmpty && !tags.contains(p.tag)) tags.add(p.tag);
    }
    final shown = _tag == null ? posts : posts.where((p) => p.tag == _tag).toList();

    return RefreshIndicator(
      onRefresh: () => _load(refresh: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (tags.length > 1)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(label: Text('blogs_all'.tr()), selected: _tag == null, onSelected: (_) => setState(() => _tag = null)),
                  ),
                  for (final t in tags)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(t), selected: _tag == t, onSelected: (_) => setState(() => _tag = t)),
                    ),
                ],
              ),
            ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Text('blogs_empty'.tr(), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
            ),
          for (final p in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: BlogCard(post: p, onTap: () => _open(p)),
            ),
        ],
      ),
    );
  }
}
