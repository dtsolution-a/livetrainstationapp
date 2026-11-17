/// A blog post as the website's public API (`/api/blogs`) returns it. The posts are
/// written and published in the website's admin panel; the app only reads them.
class BlogSummary {
  final String slug;
  final String title;
  final String excerpt;
  final String tag;
  final String readTime;
  final String author;
  final DateTime? date;
  final String coverImage;
  final bool featured;

  /// Language of this text (the app's language when the post exists in it) and the minutes to read it.
  final String lang;
  final int readMinutes;

  /// The post's page on the website (used for sharing).
  final String url;

  const BlogSummary({
    required this.slug,
    required this.title,
    required this.excerpt,
    required this.tag,
    required this.readTime,
    required this.author,
    required this.date,
    required this.coverImage,
    required this.featured,
    required this.url,
    this.lang = 'en',
    this.readMinutes = 0,
  });

  factory BlogSummary.fromJson(Map<String, dynamic> j) => BlogSummary(
        slug: j['slug']?.toString() ?? '',
        title: j['title']?.toString() ?? '',
        excerpt: j['excerpt']?.toString() ?? '',
        tag: j['tag']?.toString() ?? '',
        readTime: j['readTime']?.toString() ?? '',
        author: j['author']?.toString() ?? '',
        date: DateTime.tryParse(j['date']?.toString() ?? '')?.toLocal(),
        coverImage: j['coverImage']?.toString() ?? '',
        featured: j['featured'] == true,
        url: j['url']?.toString() ?? '',
        lang: j['lang']?.toString() ?? 'en',
        readMinutes: (j['readMinutes'] as num?)?.toInt() ?? 0,
      );
}

class BlogPost extends BlogSummary {
  /// Markdown body.
  final String content;

  const BlogPost({
    required super.slug,
    required super.title,
    required super.excerpt,
    required super.tag,
    required super.readTime,
    required super.author,
    required super.date,
    required super.coverImage,
    required super.featured,
    required super.url,
    super.lang,
    super.readMinutes,
    required this.content,
  });

  factory BlogPost.fromJson(Map<String, dynamic> j) {
    final s = BlogSummary.fromJson(j);
    return BlogPost(
      slug: s.slug,
      title: s.title,
      excerpt: s.excerpt,
      tag: s.tag,
      readTime: s.readTime,
      author: s.author,
      date: s.date,
      coverImage: s.coverImage,
      featured: s.featured,
      url: s.url,
      lang: s.lang,
      readMinutes: s.readMinutes,
      content: j['content']?.toString() ?? '',
    );
  }
}
