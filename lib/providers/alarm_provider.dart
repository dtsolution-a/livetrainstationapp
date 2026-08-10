import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/alarm_service.dart';

/// Single reactive source of truth for "is a destination alarm currently
/// armed, and for what". Backed by the same SharedPreferences keys
/// AlarmService's background isolate reads/writes — there is deliberately
/// no separate state store here, so the UI and the background service can
/// never disagree about whether an alarm is active.
///
/// All writes to alarm prefs must go through [AlarmService]; this provider
/// only reads and calls [AlarmService.stopAlarm] to cancel.
class AlarmProvider with ChangeNotifier {
  final AlarmService _alarmService;

  AlarmProvider(this._alarmService) {
    refresh();
  }

  bool _isActive = false;
  String? _trainNo;
  String? _date;
  String? _destCode;
  String? _destName;
  double? _triggerDistance;

  bool get isActive => _isActive;
  String? get trainNo => _trainNo;
  String? get date => _date;
  String? get destCode => _destCode;
  String? get destName => _destName;
  double? get triggerDistance => _triggerDistance;

  /// Re-reads alarm state from SharedPreferences. Call after starting or
  /// cancelling an alarm, and on app resume (the background isolate may
  /// have cleared the alarm — e.g. destination reached — while the app UI
  /// was backgrounded and unaware).
  Future<void> refresh() async {
    final prefs = await SharedPreferences.getInstance();
    final trainNo = prefs.getString('alarm_train_no');
    _isActive = trainNo != null;
    _trainNo = trainNo;
    _date = prefs.getString('alarm_train_date');
    _destCode = prefs.getString('alarm_dest_code');
    _destName = prefs.getString('alarm_dest_name');
    _triggerDistance = prefs.getDouble('alarm_trigger_distance');
    notifyListeners();
  }

  Future<void> cancel() async {
    await _alarmService.stopAlarm();
    await refresh();
  }
}
