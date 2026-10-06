import 'package:easy_localization/easy_localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/live_status.dart';
import '../models/train_history.dart';
import '../models/train_info.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';
import '../services/route_cache_service.dart';
import '../services/gps_tracking_service.dart';

class LiveTrackingProvider with ChangeNotifier {
  final ApiService _apiService;
  final HistoryService _historyService;
  final RouteCacheService _routeCacheService;
  final GpsTrackingService _gpsTrackingService;

  bool _isLoading = false;
  String? _error;
  LiveStatus? _liveData;
  TrainHistory? _historyData;
  bool _isGpsEstimate = false;
  double? _gpsSpeedKmh;
  double? _gpsAccuracyMeters;

  LiveTrackingProvider(
    this._apiService,
    this._historyService,
    this._routeCacheService,
    this._gpsTrackingService,
  );

  bool get isLoading => _isLoading;
  String? get error => _error;
  LiveStatus? get liveData => _liveData;
  TrainHistory? get historyData => _historyData;
  List<String> get trainHistory => _historyService.trainHistory;

  /// True when [liveData] came from the phone's GPS + cached route rather
  /// than the live API (i.e. we're offline or the API failed).
  bool get isGpsEstimate => _isGpsEstimate;
  double? get gpsSpeedKmh => _gpsSpeedKmh;
  double? get gpsAccuracyMeters => _gpsAccuracyMeters;

  Future<LiveStatus?> trackTrain(String trainNo, String date) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _liveData = await _apiService.trackTrain(trainNo, date);
      _isGpsEstimate = false;
      _gpsSpeedKmh = null;
      _gpsAccuracyMeters = null;
      await _historyService.addTrain(trainNo, _liveData!.trainName, date);
      unawaited(_routeCacheService.save(_liveData!, date, lang: _apiService.currentLang));
      return _liveData;
    } on ApiException catch (e) {
      final fallback = await _tryGpsFallback(trainNo, date);
      if (fallback != null) {
        _error = null;
        return fallback;
      }
      _error = e.message;
      return null;
    } catch (e) {
      final fallback = await _tryGpsFallback(trainNo, date);
      if (fallback != null) {
        _error = null;
        return fallback;
      }
      _error = 'err_generic'.tr();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Attempts to estimate the train's position from GPS + a previously
  /// cached route when the live API is unreachable (no internet, server
  /// down, etc). Returns null if there's no cached route for this train,
  /// no location permission, or no GPS fix available.
  Future<LiveStatus?> _tryGpsFallback(String trainNo, String date) async {
    final cachedRoute = _routeCacheService.get(trainNo, date, lang: _apiService.currentLang);
    if (cachedRoute == null) return null;

    final position = await _gpsTrackingService.getCurrentPosition();
    if (position == null) return null;

    final gpsEstimate = await _gpsTrackingService.estimate(cachedRoute, position);
    if (gpsEstimate == null) return null;

    _liveData = gpsEstimate.liveStatus;
    _isGpsEstimate = true;
    _gpsSpeedKmh = gpsEstimate.speedKmh;
    _gpsAccuracyMeters = gpsEstimate.accuracyMeters;
    return _liveData;
  }

  Future<TrainInfo?> getTrainInfo(String trainNo) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final info = await _apiService.getTrainInfo(trainNo);
      await _historyService.addTrain(trainNo, info.trainName, 'N/A');
      unawaited(_routeCacheService.saveFromTrainInfo(info, DateTime.now().toIso8601String().split('T').first, lang: _apiService.currentLang));
      return info;
    } on ApiException catch (e) {
      _error = e.message;
      return null;
    } catch (e) {
      _error = 'err_generic'.tr();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TrainHistory?> getTrainHistory(String trainNo, String date) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _historyData = await _apiService.getTrainHistory(trainNo, date);
      await _historyService.addTrain(trainNo, _historyData!.trainName, date);
      return _historyData;
    } on ApiException catch (e) {
      _error = e.message;
      return null;
    } catch (e) {
      _error = 'err_generic'.tr();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearLive() {
    _liveData = null;
    _error = null;
    _isGpsEstimate = false;
    _gpsSpeedKmh = null;
    _gpsAccuracyMeters = null;
    notifyListeners();
  }

  void clearHistory() {
    _historyData = null;
    _error = null;
    notifyListeners();
  }
}
