import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/pnr_status.dart';
import '../models/train_info.dart';
import '../models/live_status.dart';
import '../models/train_history.dart';
import '../models/search_result.dart';
import '../models/availability.dart';
import '../models/fare.dart';
import '../models/station_board.dart';
import '../models/train_exception.dart';
import '../models/reservation.dart';
import '../models/blog_post.dart';
import '../utils/api_messages.dart';
import 'station_lookup_service.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;

  /// Machine-readable error code from the API (e.g. "API:DATA_NOT_AVAILABLE"), if it sent one.
  final String? code;

  ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
    this.code,
  });

  /// The API had no data for this request (wrong class/route/date, or not bookable).
  bool get isDataNotAvailable => code?.contains('DATA_NOT_AVAILABLE') ?? false;

  @override
  String toString() => message;
}

class ApiService {

  Future<List<TrainException>> getTrainExceptions(String date) async {
    final response = await _get('/trains/exceptions?date=$date');
    final data = response['data'] as Map<String, dynamic>?;
    if (data == null) return [];
    
    final exceptionsList = data['exceptions'] as List<dynamic>?;
    if (exceptionsList == null) return [];
    
    return exceptionsList.map((e) => TrainException.fromJson(e as Map<String, dynamic>)).toList();
  }

  String currentLang = 'en';
  static const _timeout = Duration(seconds: 15);
  static const baseUrl = 'https://squid-app-plx4l.ondigitalocean.app/api';
  /// The website that serves the blog API. `--dart-define=SITE_BASE=...` points a test build at another server.
  static const siteBase = String.fromEnvironment('SITE_BASE', defaultValue: 'https://livetrainstation.com');
  static const _railRadarBase = 'https://api.railradar.in/v1';
  // TODO: move RailRadar calls behind the proxy so this key is not shipped in the app.
  static const _railRadarHeaders = {'Authorization': 'Bearer rg_5175748b73d94b0fa785f5ae5a112435'};

  ApiMessages get _msg => ApiMessages.of(currentLang);

  String get _noInternetMessage => _msg.noInternet;

  String get _timeoutMessage => _msg.timeout;

  String get _serviceUnavailableMessage => _msg.unavailable;

  String _friendlyErrorMessage(int statusCode, Map<String, dynamic> body) {
    if (statusCode >= 500) {
      return _serviceUnavailableMessage;
    }

    final err = body['error'];
    final raw = ((err is Map ? err['message'] : err) ?? body['message'] ?? '').toString().trim();
    if (raw.isEmpty) {
      return _serviceUnavailableMessage;
    }

    final lower = raw.toLowerCase();
    const technicalPatterns = [
      'route not found',
      'exception',
      'econn',
      'etimedout',
      'enotfound',
      'socket',
      'axios',
      'railradar',
      'internal server',
      'bad gateway',
      'service unavailable',
      'gateway timeout',
      'unexpected',
      'syntaxerror',
      'typeerror',
      'failed to fetch',
      'status code',
      'request failed',
      'could not reach',
      'error:',
      'html',
    ];
    for (final pattern in technicalPatterns) {
      if (lower.contains(pattern)) {
        return _serviceUnavailableMessage;
      }
    }

    if (lower.contains('train not found') || lower.contains('invalid train')) {
      return _msg.trainNotFound;
    }

    if (lower.contains('live') && lower.contains('not available')) {
      return _msg.liveUnavailable;
    }

    return raw;
  }

  Future<Map<String, dynamic>> _requestJson(
    Uri uri, {
    Map<String, String>? headers,
  }) async {
    late final http.Response response;
    try {
      response = await http.get(uri, headers: headers).timeout(_timeout);
    } on TimeoutException {
      throw ApiException(_timeoutMessage, isNetworkError: true);
    } catch (_) {
      throw ApiException(_noInternetMessage, isNetworkError: true);
    }

    Map<String, dynamic> body;
    try {
      body = json.decode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw ApiException(_serviceUnavailableMessage, statusCode: response.statusCode);
    }

    if (response.statusCode != 200 || body['success'] != true) {
      final err = body['error'];
      throw ApiException(
        _friendlyErrorMessage(response.statusCode, body),
        statusCode: response.statusCode,
        code: err is Map ? err['code']?.toString() : null,
      );
    }

    return body;
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final sep = path.contains('?') ? '&' : '?';
    final uri = Uri.parse('$baseUrl$path${sep}lang=$currentLang');
    return _requestJson(uri);
  }

  Future<Map<String, dynamic>> getAdsConfig() async {
    try {
      final body = await _get('/ads/config');
      return body['data'] as Map<String, dynamic>;
    } catch (e) {
      print('Failed to get ads config: $e');
      return {};
    }
  }

  Future<Map<String, dynamic>?> getAppUpdateConfig() async {
    try {
      final body = await _get('/app/version');
      return body['data'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<PnrStatus> checkPNRStatus(String pnr) async {
    final body = await _get('/pnr/$pnr');
    return PnrStatus.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<TrainInfo> getTrainInfo(String trainNo) async {
    final body = await _get('/train/$trainNo');
    return TrainInfo.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<LiveStatus> trackTrain(String trainNo, String date) async {
    final query = [
      if (date.isNotEmpty) 'date=$date',
      'lang=$currentLang',
    ].join('&');
    final url = 'https://api.railradar.in/v1/trains/$trainNo/live?$query';
    final body = await _requestJson(
      Uri.parse(url),
      headers: _railRadarHeaders,
    );

    final status = LiveStatus.fromJson(body['data'] as Map<String, dynamic>);
    return _localizeDiversion(status);
  }

  /// The API translates train/route names for `lang=hi` but leaves the names
  /// inside the diversion details in English, so swap them from the bundled
  /// Hindi station table.
  Future<LiveStatus> _localizeDiversion(LiveStatus status) async {
    final d = status.diversion;
    if (d == null || currentLang == 'en') return status;
    try {
      final codes = {d.fromCode, d.toCode, ...d.skipped.map((s) => s.code)};
      final names = await StationLookupService.instance.stationNames(codes, currentLang);
      return status.copyWith(diversion: d.withNames(names));
    } catch (_) {
      return status;
    }
  }

  String _day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Name, end stations and the classes the train actually runs.
  Future<TrainBasics> getTrainBasics(String trainNo) async {
    final body = await _requestJson(Uri.parse('$_railRadarBase/trains/$trainNo'), headers: _railRadarHeaders);
    return TrainBasics.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Live blog posts, as published from the website's admin panel (featured first, then newest).
  Future<List<BlogSummary>> getBlogs({String lang = 'en'}) async {
    final body = await _requestJson(Uri.parse('$siteBase/api/blogs?lang=${Uri.encodeQueryComponent(lang)}'));
    final posts = (body['data'] as Map<String, dynamic>?)?['posts'] as List<dynamic>? ?? const [];
    return posts
        .whereType<Map<String, dynamic>>()
        .map(BlogSummary.fromJson)
        .where((p) => p.slug.isNotEmpty && p.title.isNotEmpty)
        .toList();
  }

  Future<BlogPost> getBlog(String slug, {String lang = 'en'}) async {
    final body = await _requestJson(Uri.parse('$siteBase/api/blogs/${Uri.encodeComponent(slug)}?lang=${Uri.encodeQueryComponent(lang)}'));
    return BlogPost.fromJson(body['data'] as Map<String, dynamic>);
  }

  /// Every train that goes from [from] to [to] (any day; filter by weekday on the caller's side).
  Future<List<TrainBetween>> getTrainsBetween(String from, String to) async {
    final body = await _requestJson(Uri.parse('$_railRadarBase/trains/between/$from/$to'), headers: _railRadarHeaders);
    final data = body['data'];
    final list = data is Map<String, dynamic> ? data['trains'] : data;
    return (list as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TrainBetween.fromJson)
        .where((t) => t.number.isNotEmpty)
        .toList();
  }

  /// Seat status for the 14 days starting at [date].
  Future<SeatCalendar> getSeatCalendar({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) async {
    final uri = Uri.parse('$_railRadarBase/trains/$trainNo/seats').replace(queryParameters: {
      'source': from,
      'destination': to,
      'journeyDate': _day(date),
      'classCode': classCode,
      'quotaCode': quota,
    });
    final body = await _requestJson(uri, headers: _railRadarHeaders);
    return SeatCalendar.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<FareQuote> getFareQuote({
    required String trainNo,
    required String from,
    required String to,
    required DateTime date,
    required String classCode,
    String quota = 'GN',
  }) async {
    final uri = Uri.parse('$_railRadarBase/trains/$trainNo/fare').replace(queryParameters: {
      'source': from,
      'destination': to,
      'journeyDate': _day(date),
      'classCode': classCode,
      'quotaCode': quota,
    });
    final body = await _requestJson(uri, headers: _railRadarHeaders);
    return FareQuote.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<TrainHistory> getTrainHistory(String trainNo, String date) async {
    final body = await _get('/train/$trainNo/history?date=$date');
    return TrainHistory.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<List<TrainSearchResult>> searchTrainBetweenStations(String from, String to) async {
    final body = await _get('/search?from=$from&to=$to');
    // Older proxy builds returned a bare list; current ones wrap it as
    // {from, to, trains: [...]}.
    final raw = body['data'];
    final data = raw is List<dynamic>
        ? raw
        : (raw is Map<String, dynamic> ? raw['trains'] as List<dynamic>? ?? const [] : const []);
    return data.map((t) => TrainSearchResult.fromJson(t as Map<String, dynamic>)).toList();
  }

  Future<Availability> getAvailability(
    String trainNo,
    String from,
    String to,
    String date,
    String travelClass,
    String quota,
  ) async {
    final body = await _get('/availability?trainNo=$trainNo&from=$from&to=$to&date=$date&coach=$travelClass&quota=$quota');
    return Availability.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<FareBreakdown> fareLookup(
    String trainNo,
    String from,
    String to,
    String date,
    String travelClass,
    String quota,
  ) async {
    final body = await _get('/fare?trainNo=$trainNo&from=$from&to=$to&date=$date&class=$travelClass&quota=$quota');
    return FareBreakdown.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<StationBoard> getStationBoard(String code, int hours) async {
    final body = await _get('/station/$code/live?hours=$hours');
    return StationBoard.fromJson(body['data'] as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> getCoachPosition(String trainNumber) async {
    final body = await _get('/train/$trainNumber/coaches');
    return body['data'] as Map<String, dynamic>? ?? const {};
  }
}