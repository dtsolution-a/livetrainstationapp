import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/models/blog_post.dart';

void main() {
  final json = {
    'slug': 'irctc-tatkal-booking-tips',
    'title': 'How to Book Tatkal Tickets',
    'excerpt': 'Step-by-step guide.',
    'tag': 'Tips',
    'readTime': '5 min read',
    'author': 'Live Train Station Team',
    'date': '2024-12-15T00:00:00.000Z',
    'coverImage': 'https://livetrainstation.com/uploads/abc.jpg',
    'featured': true,
    'url': 'https://livetrainstation.com/blogs/irctc-tatkal-booking-tips',
  };

  test('summary parses all fields', () {
    final s = BlogSummary.fromJson(json);
    expect(s.slug, 'irctc-tatkal-booking-tips');
    expect(s.title, 'How to Book Tatkal Tickets');
    expect(s.tag, 'Tips');
    expect(s.featured, isTrue);
    expect(s.date, isNotNull);
    expect(s.coverImage, endsWith('abc.jpg'));
  });

  test('missing or odd fields do not crash', () {
    final s = BlogSummary.fromJson({'slug': 'x', 'title': 'T', 'date': 'not a date', 'featured': 'yes'});
    expect(s.excerpt, '');
    expect(s.coverImage, '');
    expect(s.date, isNull);
    expect(s.featured, isFalse);
  });

  test('post carries the markdown body', () {
    final p = BlogPost.fromJson({...json, 'content': '## Hello\n\n**bold**'});
    expect(p.content, '## Hello\n\n**bold**');
    expect(p.title, 'How to Book Tatkal Tickets');
  });
}
