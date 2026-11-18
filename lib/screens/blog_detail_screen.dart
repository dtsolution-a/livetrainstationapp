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

/// One post, laid out for reading on a phone: the title comes first (before any picture), then who/when/how
/// long, then the cover, a short lead and the article in a larger, looser type. A thin bar at the top shows
/// how far you have read and the "Aa" button steps the text size (remembered while the app is open).
class BlogDetailScreen extends StatefulWidget {
  final BlogSummary summary;
  const BlogDetailScreen({super.key, required this.summary});

  @override
  State<BlogDetailScreen> createState() => _BlogDetailScreenState();
}

class _BlogDetailScreenState extends State<BlogDetailScreen> {
  static const _scales = [1.0, 1.15, 1.3];
  static int _scaleIndex = 0; // static: the choice sticks from post to post

  late final BlogService _svc = BlogService(context.read<ApiService>());
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<double> _progress = ValueNotifier(0);
  BlogPost? _post;
  String? _error;

  String? _lang;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      _progress.value = max <= 0 ? 0 : (_scroll.offset / max).clamp(0.0, 1.0);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _progress.dispose();
    super.dispose();
  }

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

  MarkdownStyleSheet _sheet(ThemeData theme, Color muted) {
    final onSurface = theme.colorScheme.onSurface;
    final body = theme.textTheme.bodyLarge?.copyWith(fontSize: 17.5, height: 1.75, color: onSurface.withValues(alpha: 0.92));
    return MarkdownStyleSheet.fromTheme(theme).copyWith(
      p: body,
      pPadding: const EdgeInsets.only(bottom: 2),
      blockSpacing: 18,
      h2: theme.textTheme.titleLarge?.copyWith(fontSize: 22, fontWeight: FontWeight.w800, height: 1.3),
      h2Padding: const EdgeInsets.only(top: 14),
      h3: theme.textTheme.titleLarge?.copyWith(fontSize: 19, fontWeight: FontWeight.w800, height: 1.3),
      h3Padding: const EdgeInsets.only(top: 8),
      h4: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      listBullet: body,
      listIndent: 22,
      listBulletPadding: const EdgeInsets.only(right: 6),
      blockquote: body?.copyWith(fontStyle: FontStyle.italic, color: muted),
      blockquoteDecoration: BoxDecoration(
        border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4)),
      ),
      blockquotePadding: const EdgeInsets.only(left: 14, top: 4, bottom: 4),
      tableBorder: TableBorder.all(color: AppTheme.borderColor(context)),
      tableCellsPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      tableHead: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w800),
      tableBody: theme.textTheme.bodyMedium?.copyWith(height: 1.45),
      a: TextStyle(color: theme.colorScheme.primary, decoration: TextDecoration.underline),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 14,
        color: theme.colorScheme.primary,
        backgroundColor: AppTheme.borderColor(context).withValues(alpha: 0.6),
      ),
      horizontalRuleDecoration: BoxDecoration(border: Border(top: BorderSide(color: AppTheme.borderColor(context)))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = widget.summary;
    final muted = AppTheme.mutedColor(context);
    final post = _post;
    final mq = MediaQuery.of(context);
    final scaler = TextScaler.linear(_scales[_scaleIndex]);

    return Scaffold(
      appBar: AppBar(
        title: Text('blogs_title'.tr()),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(3),
          child: ValueListenableBuilder<double>(
            valueListenable: _progress,
            builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 3, backgroundColor: Colors.transparent),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Aa',
            icon: const Icon(Icons.text_fields_rounded),
            onPressed: () => setState(() => _scaleIndex = (_scaleIndex + 1) % _scales.length),
          ),
          IconButton(
            tooltip: 'share',
            icon: const Icon(Icons.share_rounded),
            onPressed: s.url.isEmpty ? null : () => SharePlus.instance.share(ShareParams(text: '${s.title}\n${s.url}')),
          ),
        ],
      ),
      body: SafeArea(
        child: MediaQuery(
          data: mq.copyWith(textScaler: scaler),
          child: ListView(
            controller: _scroll,
            padding: EdgeInsets.zero,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title first: what the reader came for.
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        BlogTagChip(s.tag),
                        if (s.readMinutes > 0 || s.readTime.isNotEmpty) _meta(theme, Icons.schedule_rounded, blogReadTime(s)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.title,
                      style: theme.textTheme.headlineMedium?.copyWith(fontSize: 28, fontWeight: FontWeight.w800, height: 1.2, letterSpacing: -0.3),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 14,
                      runSpacing: 6,
                      children: [
                        if (s.author.isNotEmpty) _meta(theme, Icons.person_outline_rounded, s.author),
                        if (s.date != null) _meta(theme, Icons.calendar_today_rounded, blogDate(s.date)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (s.coverImage.isNotEmpty) ...[
                      ClipRRect(borderRadius: BorderRadius.circular(18), child: BlogCover(url: s.coverImage, height: 190)),
                      const SizedBox(height: 20),
                    ],
                    if (s.excerpt.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.only(left: 14),
                        decoration: BoxDecoration(border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4))),
                        child: Text(s.excerpt, style: theme.textTheme.titleMedium?.copyWith(color: muted, height: 1.55, fontWeight: FontWeight.w500)),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (post != null)
                      MarkdownBody(
                        data: post.content,
                        styleSheet: _sheet(theme, muted),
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
                      const SizedBox(height: 28),
                      OutlinedButton.icon(
                        onPressed: () => _openLink(s.url),
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: Text('blogs_open_web'.tr()),
                      ),
                    ],
                    const SizedBox(height: 36),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _meta(ThemeData theme, IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.mutedColor(context)),
          const SizedBox(width: 5),
          Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor(context))),
        ],
      );
}
