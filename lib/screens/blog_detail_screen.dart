import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/blog_post.dart';
import '../services/api_service.dart';
import '../services/blog_service.dart';
import '../theme/app_theme.dart';
import '../widgets/blog_card.dart';

/// One post. The header (cover, tag, title) shows at once from the list data; the
/// Markdown body is fetched and then rendered.
class BlogDetailScreen extends StatefulWidget {
  final BlogSummary summary;
  const BlogDetailScreen({super.key, required this.summary});

  @override
  State<BlogDetailScreen> createState() => _BlogDetailScreenState();
}

class _BlogDetailScreenState extends State<BlogDetailScreen> {
  late final BlogService _svc = BlogService(context.read<ApiService>());
  BlogPost? _post;
  String? _error;

  String? _lang;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = context.locale.languageCode;
    if (lang != _lang) {
      _lang = lang;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final p = await _svc.post(widget.summary.slug, lang: _lang ?? 'en');
      if (mounted) setState(() => _post = p);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'err_generic'.tr());
    }
  }

  Future<void> _openLink(String? href) async {
    final uri = href == null ? null : Uri.tryParse(href);
    if (uri == null || !(uri.scheme == 'https' || uri.scheme == 'http' || uri.scheme == 'mailto')) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.summary;
    final muted = AppTheme.mutedColor(context);
    final post = _post;

    final sheet = MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
      h2: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
      h3: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      h4: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      listBullet: theme.textTheme.bodyLarge,
      blockquote: theme.textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic, color: muted),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4)),
      ),
      blockquotePadding: const EdgeInsets.only(left: 14, top: 4, bottom: 4),
      tableBorder: TableBorder.all(color: AppTheme.borderColor(context)),
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      tableHead: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
      tableBody: theme.textTheme.bodyMedium,
      a: TextStyle(color: theme.colorScheme.primary, decoration: TextDecoration.underline),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        color: theme.colorScheme.primary,
        backgroundColor: AppTheme.borderColor(context).withValues(alpha: 0.6),
      ),
      horizontalRuleDecoration: BoxDecoration(border: Border(top: BorderSide(color: AppTheme.borderColor(context)))),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('blogs_title'.tr()),
        actions: [
          IconButton(
            tooltip: 'share',
            icon: const Icon(Icons.share_rounded),
            onPressed: s.url.isEmpty ? null : () => SharePlus.instance.share(ShareParams(text: '${s.title}\n${s.url}')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            BlogCover(url: s.coverImage, height: 200),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 10,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      BlogTagChip(s.tag),
                      if (s.readMinutes > 0 || s.readTime.isNotEmpty) _meta(theme, Icons.schedule_rounded, blogReadTime(s)),
                      if (s.date != null) _meta(theme, Icons.calendar_today_rounded, blogDate(s.date)),
                      if (s.author.isNotEmpty) _meta(theme, Icons.person_outline_rounded, s.author),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(s.title, style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, height: 1.25)),
                  if (s.excerpt.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.only(left: 14),
                      decoration: BoxDecoration(border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4))),
                      child: Text(s.excerpt, style: theme.textTheme.bodyLarge?.copyWith(color: muted, height: 1.5)),
                    ),
                  ],
                  const SizedBox(height: 20),
                  if (post != null)
                    MarkdownBody(
                      data: post.content,
                      styleSheet: sheet,
                      onTapLink: (_, href, _) => _openLink(href),
                      imageBuilder: (uri, title, alt) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            uri.toString(),
                            width: double.infinity,
                            fit: BoxFit.fitWidth,
                            errorBuilder: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                      ),
                    )
                  else if (_error != null)
                    Column(
                      children: [
                        Text(_error!, style: theme.textTheme.bodyMedium),
                        const SizedBox(height: 10),
                        OutlinedButton(onPressed: _load, child: Text('retry'.tr())),
                      ],
                    )
                  else
                    const Padding(padding: EdgeInsets.symmetric(vertical: 32), child: Center(child: CircularProgressIndicator())),
                  if (s.url.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: () => _openLink(s.url),
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      label: Text('blogs_open_web'.tr()),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _meta(ThemeData theme, IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppTheme.mutedColor(context)),
          const SizedBox(width: 4),
          Text(text, style: theme.textTheme.bodySmall),
        ],
      );
}
