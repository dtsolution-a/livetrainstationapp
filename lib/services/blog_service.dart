import '../models/blog_post.dart';
import 'api_service.dart';

/// Blog posts from the website in the app's language, remembered for a few minutes so the
/// Home preview and the Blogs screen share one request, and reopening a post is instant.
class BlogService {
  BlogService(this._api);

  final ApiService _api;

  static const _ttl = Duration(minutes: 5);

  static final Map<String, Future<List<BlogSummary>>> _lists = {};
  static final Map<String, DateTime> _listAt = {};
  static final Map<String, Future<BlogPost>> _posts = {};

  /// Drop everything (pull-to-refresh).
  static void clearCache() {
    _lists.clear();
    _listAt.clear();
    _posts.clear();
  }

  Future<List<BlogSummary>> posts({String lang = 'en', bool refresh = false}) {
    if (refresh) clearCache();
    final cached = _lists[lang];
    final at = _listAt[lang];
    if (cached != null && at != null && DateTime.now().difference(at) < _ttl) return cached;
    final f = _api.getBlogs(lang: lang);
    _lists[lang] = f;
    _listAt[lang] = DateTime.now();
    f.then<void>((_) {}, onError: (Object _) {
      if (identical(_lists[lang], f)) _lists.remove(lang); // do not remember failures
    });
    return f;
  }

  Future<BlogPost> post(String slug, {String lang = 'en'}) {
    final key = '$lang/$slug';
    final cached = _posts[key];
    if (cached != null) return cached;
    final f = _api.getBlog(slug, lang: lang);
    _posts[key] = f;
    f.then<void>((_) {}, onError: (Object _) => _posts.remove(key));
    return f;
  }
}
