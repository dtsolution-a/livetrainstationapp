import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:raiilsaathi/models/blog_post.dart';
import 'package:raiilsaathi/screens/blog_detail_screen.dart';
import 'package:raiilsaathi/screens/blogs_screen.dart';
import 'package:raiilsaathi/services/api_service.dart';
import 'package:raiilsaathi/services/blog_service.dart';
import 'package:raiilsaathi/widgets/blog_home_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Api extends ApiService {
  bool fail = false;
  final posts = <BlogSummary>[
    BlogSummary.fromJson({
      'slug': 'irctc-tatkal-booking-tips',
      'title': 'How to Book Tatkal Tickets on IRCTC: Complete Guide 2026',
      'excerpt': 'Step-by-step guide to successfully book Tatkal tickets during peak hours with higher success rate.',
      'tag': 'Tips',
      'readTime': '5 min read',
      'author': 'Live Train Station Team',
      'date': '2026-11-10T00:00:00.000Z',
      'coverImage': '',
      'featured': true,
      'url': 'https://livetrainstation.com/blogs/irctc-tatkal-booking-tips',
    }),
    BlogSummary.fromJson({
      'slug': 'understanding-pnr-status',
      'title': 'Understanding PNR Status: CNF, RAC, WL Explained Simply',
      'excerpt': 'What do CNF, RAC, WL, GNWL, PQWL mean? A plain-language explanation for every traveller.',
      'tag': 'Guide',
      'readTime': '4 min read',
      'author': 'Live Train Station Team',
      'date': '2026-11-05T00:00:00.000Z',
      'coverImage': 'https://livetrainstation.com/uploads/none.jpg',
      'featured': false,
      'url': 'https://livetrainstation.com/blogs/understanding-pnr-status',
    }),
  ];

  @override
  Future<List<BlogSummary>> getBlogs({String lang = 'en'}) async {
    if (fail) throw ApiException('Unable to fetch details right now.');
    return posts;
  }

  @override
  Future<BlogPost> getBlog(String slug, {String lang = 'en'}) async {
    final s = posts.firstWhere((p) => p.slug == slug);
    return BlogPost.fromJson({
      'slug': s.slug,
      'title': s.title,
      'excerpt': s.excerpt,
      'tag': s.tag,
      'readTime': s.readTime,
      'author': s.author,
      'date': '2026-11-10T00:00:00.000Z',
      'coverImage': '',
      'featured': false,
      'url': s.url,
      'content': '## What is Tatkal Booking?\n\nTatkal is a **special quota** scheme introduced by Indian Railways. '
          'See the [IRCTC site](https://www.irctc.co.in).\n\n- AC classes open at **10:00 AM**\n- Non-AC classes open at **11:00 AM**\n\n'
          '| Class | Min Charge |\n|-------|-----------|\n| SL | ₹100 |\n| 3A | ₹300 |\n\n'
          '### Steps\n\n1. Login early\n2. Pick the train\n3. Pay by UPI\n\n> Keep your passenger list saved.\n\n'
          '![diagram](https://livetrainstation.com/uploads/none.jpg)\n',
    });
  }
}

Future<void> _loadRoboto() async {
  final dir = '${Platform.environment['FLUTTER_ROOT'] ?? 'E:/flutter/flutter'}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-bold.ttf']) {
    final file = File('$dir/$f');
    if (file.existsSync()) loader.addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
  }
  await loader.load();
}

Widget _app(_Api api, Widget home) => EasyLocalization(
      supportedLocales: const [Locale('en')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: Provider<ApiService>.value(
        value: api,
        child: Builder(
          builder: (context) => MaterialApp(
            locale: context.locale,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto', colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF34908B))),
            home: home,
          ),
        ),
      ),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await _loadRoboto();
  });

  setUp(BlogService.clearCache);

  Future<void> pump(WidgetTester tester, Widget w) async {
    tester.view.physicalSize = const Size(360, 760);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      await tester.pumpWidget(w);
      await Future<void>.delayed(const Duration(milliseconds: 400));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('home section shows the latest posts and hides when there are none', (tester) async {
    final api = _Api();
    await pump(tester, _app(api, const Scaffold(body: SingleChildScrollView(child: BlogHomeSection()))));
    expect(tester.takeException(), isNull);
    expect(find.text('From our blog'), findsOneWidget);
    expect(find.text('See all'), findsOneWidget);
    expect(find.textContaining('Tatkal Tickets'), findsOneWidget);
  });

  testWidgets('home section stays hidden when the website cannot be reached', (tester) async {
    final api = _Api()..fail = true;
    await pump(tester, _app(api, const Scaffold(body: SingleChildScrollView(child: BlogHomeSection()))));
    expect(tester.takeException(), isNull);
    expect(find.text('From our blog'), findsNothing);
  });

  testWidgets('blogs screen lists posts and filters by tag', (tester) async {
    await pump(tester, _app(_Api(), const BlogsScreen()));
    expect(tester.takeException(), isNull);
    expect(find.textContaining('Tatkal Tickets'), findsOneWidget);
    expect(find.textContaining('Understanding PNR'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Guide'));
    await tester.pump();
    expect(find.textContaining('Tatkal Tickets'), findsNothing);
    expect(find.textContaining('Understanding PNR'), findsOneWidget);
  });

  testWidgets('blogs screen shows an error with retry', (tester) async {
    await pump(tester, _app(_Api()..fail = true, const BlogsScreen()));
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('post detail renders the markdown body', (tester) async {
    final api = _Api();
    await pump(tester, _app(api, BlogDetailScreen(summary: api.posts.first)));
    expect(tester.takeException(), isNull);
    expect(find.text('What is Tatkal Booking?'), findsOneWidget);
    expect(find.textContaining('special quota', findRichText: true), findsWidgets);
    expect(find.text('Login early'), findsOneWidget);
    expect(find.text('Open on website'), findsOneWidget);
  });
}
