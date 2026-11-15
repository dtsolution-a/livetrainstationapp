import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import '../screens/live_screen.dart';
import 'alarm_service.dart' show NavigationService;

/// A shared tracking link: `https://livetrainstation.com/live?train=12951&date=2026-11-15`.
class LiveLink {
  final String train;
  final DateTime? date;
  const LiveLink(this.train, this.date);
}

/// Opens shared live-tracking links inside the app.
///
/// A link that arrives before the first screen is up (cold start, or while the
/// user is still on onboarding) is held until [markReady] is called.
class DeepLinkService {
  DeepLinkService._();
  static final DeepLinkService instance = DeepLinkService._();

  static const _hosts = {'livetrainstation.com', 'www.livetrainstation.com'};

  StreamSubscription<Uri>? _sub;
  Uri? _pending;
  bool _ready = false;
  String? _lastKey;
  DateTime _lastAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Returns the train (and journey date) a link points at, or null for any other link.
  static LiveLink? parse(Uri uri) {
    if (uri.scheme != 'https' || !_hosts.contains(uri.host)) return null;
    if (!(uri.path == '/live' || uri.path.startsWith('/live/'))) return null;
    final train = uri.queryParameters['train'] ?? '';
    if (!RegExp(r'^\d{5}$').hasMatch(train)) return null;
    final raw = uri.queryParameters['date'] ?? '';
    DateTime? date;
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(raw)) {
      final d = DateTime.tryParse(raw);
      if (d != null) date = DateTime(d.year, d.month, d.day);
    }
    return LiveLink(train, date);
  }

  Future<void> init() async {
    try {
      final links = AppLinks();
      final initial = await links.getInitialLink();
      if (initial != null) _handle(initial);
      _sub ??= links.uriLinkStream.listen(_handle, onError: (_) {});
    } catch (e) {
      debugPrint('Deep links unavailable: $e');
    }
  }

  /// Call once the home screen is on its way: any held link opens now.
  void markReady() {
    _ready = true;
    final p = _pending;
    _pending = null;
    if (p != null) _open(p);
  }

  void _handle(Uri uri) {
    if (parse(uri) == null) return;
    // The same link can reach us twice (initial link + stream): open it once.
    final key = uri.toString();
    final now = DateTime.now();
    if (key == _lastKey && now.difference(_lastAt) < const Duration(seconds: 3)) return;
    _lastKey = key;
    _lastAt = now;
    if (_ready) {
      _open(uri);
    } else {
      _pending = uri;
    }
  }

  void _open(Uri uri) {
    final link = parse(uri);
    final nav = NavigationService.navigatorKey.currentState;
    if (link == null || nav == null) return;
    nav.push(MaterialPageRoute(
      builder: (_) => LiveScreen(initialQuery: link.train, initialDate: link.date),
    ));
  }
}
