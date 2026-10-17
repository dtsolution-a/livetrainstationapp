import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../models/pnr_status.dart';
import '../services/api_service.dart';
import '../services/history_service.dart';

class PnrProvider with ChangeNotifier {
  final ApiService _apiService;
  final HistoryService _historyService;

  bool _isLoading = false;
  String? _error;
  PnrStatus? _pnrData;

  PnrProvider(this._apiService, this._historyService);

  bool get isLoading => _isLoading;
  String? get error => _error;
  PnrStatus? get pnrData => _pnrData;
  List<String> get history => _historyService.pnrHistory;

  Future<PnrStatus?> checkPnr(String pnr) async {
    if (pnr.length != 10) {
      _error = 'err_pnr_digits'.tr();
      notifyListeners();
      return null;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _pnrData = await _apiService.checkPNRStatus(pnr);
      await _historyService.addPnr(pnr);
      return _pnrData;
    } on ApiException catch (e) {
      _error = e.isNetworkError ? e.message : 'err_pnr_correct'.tr();
      return null;
    } catch (e) {
      _error = 'err_pnr_correct'.tr();
      return null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _pnrData = null;
    _error = null;
    notifyListeners();
  }
}
