import 'package:flutter/material.dart';
import '../models/live_status.dart';
import '../models/train_history.dart';
import '../models/train_info.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';

class LiveTrackingProvider with ChangeNotifier {
  final ApiService _apiService;
  final HistoryService _historyService;

  bool _isLoading = false;
  String? _error;
  LiveStatus? _liveData;
  TrainHistory? _historyData;

  LiveTrackingProvider(this._apiService, this._historyService);

  bool get isLoading => _isLoading;
  String? get error => _error;
  LiveStatus? get liveData => _liveData;
  TrainHistory? get historyData => _historyData;
  List<String> get trainHistory => _historyService.trainHistory;

  Future<LiveStatus?> trackTrain(String trainNo, String date) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _liveData = await _apiService.trackTrain(trainNo, date);
      await _historyService.addTrain(trainNo, _liveData!.trainName, date);
      return _liveData;
    } on ApiException catch (e) {
      _error = e.message;
      return null;
    } catch (e) {
      _error = 'An error occurred. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<TrainInfo?> getTrainInfo(String trainNo) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final info = await _apiService.getTrainInfo(trainNo);
      await _historyService.addTrain(trainNo, info.trainName, 'N/A');
      return info;
    } on ApiException catch (e) {
      _error = e.message;
      return null;
    } catch (e) {
      _error = 'An error occurred. Please try again.';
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
      _error = 'An error occurred. Please try again.';
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearLive() {
    _liveData = null;
    _error = null;
    notifyListeners();
  }

  void clearHistory() {
    _historyData = null;
    _error = null;
    notifyListeners();
  }
}
