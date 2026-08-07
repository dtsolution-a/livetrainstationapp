import 'package:flutter/material.dart';
import '../models/search_result.dart';
import '../models/availability.dart';
import '../models/fare.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';

class SearchProvider with ChangeNotifier {
  final ApiService _apiService;
  final HistoryService _historyService;

  bool _isLoading = false;
  String? _error;
  List<TrainSearchResult>? _searchResults;
  Availability? _availabilityData;
  FareBreakdown? _fareData;

  SearchProvider(this._apiService, this._historyService);

  bool get isLoading => _isLoading;
  String? get error => _error;
  List<TrainSearchResult>? get searchResults => _searchResults;
  Availability? get availabilityData => _availabilityData;
  FareBreakdown? get fareData => _fareData;
  List<String> get stationHistory => _historyService.stationHistory;
  List<String> get routeHistory => _historyService.routeHistory;

  Future<List<TrainSearchResult>?> searchTrains(String from, String to) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _searchResults = await _apiService.searchTrainBetweenStations(from, to);
      await _historyService.addStation(from);
      await _historyService.addStation(to);
      await _historyService.addRoute(from, to);
      return _searchResults;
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

  Future<Availability?> getAvailability(
    String trainNo,
    String from,
    String to,
    String date,
    String travelClass,
    String quota,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _availabilityData = await _apiService.getAvailability(trainNo, from, to, date, travelClass, quota);
      return _availabilityData;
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

  Future<FareBreakdown?> getFare(
    String trainNo,
    String from,
    String to,
    String date,
    String travelClass,
    String quota,
  ) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _fareData = await _apiService.fareLookup(trainNo, from, to, date, travelClass, quota);
      return _fareData;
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

  void clearSearch() {
    _searchResults = null;
    _error = null;
    notifyListeners();
  }

  void clearAvailability() {
    _availabilityData = null;
    _error = null;
    notifyListeners();
  }

  void clearFare() {
    _fareData = null;
    _error = null;
    notifyListeners();
  }
}
