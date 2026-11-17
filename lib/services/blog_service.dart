import '../models/blog_post.dart';
import 'api_service.dart';

/// Blog posts from the website, remembered for a few minutes so the Home preview
/// and the Blogs screen share one request, and reopening a post is instant.
class BlogService {
  BlogService(this._api);

  final ApiService _api;

  static const _ttl = Duration(minutes: 5);

  static Future<List<BlogSummary>>? _list;
  static DateTime _listAt = DateTime.fromMillisecondsSinceEpoch(0);
  static final Map<String, Future<BlogPost>> _posts = {};

  /// Drop everything (pull-to-refresh).
  static void clearCache() {
    _list = null;
    _posts.clear();
  }

  Future<List<BlogSummary>> posts({bool refresh = false}) {
    if (refresh) clearCache();
    final cached = _list;
    if (cached != null && DateTime.now().difference(_listAt) < _ttl) return cached;
    final f = _api.getBlogs();
    _list = f;
    _listAt = DateTime.now();
    f.then<void>((_) {}, onError: (Object _) {
      if (identical(_list, f)) _list = null; // do not remember failures
    });
    return f;
  }

  Future<BlogPost> post(String slug) {
    final cached = _posts[slug];
    if (cached != null) return cached;
    final f = _api.getBlog(slug);
    _posts[slug] = f;
    f.then<void>((_) {}, onError: (Object _) => _posts.remove(slug));
    return f;
  }
}
