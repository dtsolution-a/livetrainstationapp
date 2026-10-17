import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Optional "show app over lock screen / turn screen on" behaviour. Off by
/// default; the Activity flags are toggled at runtime through a MethodChannel.
class LockScreenService {
  LockScreenService._();
  static final instance = LockScreenService._();

  static const _channel = MethodChannel('rail/lock_screen');
  static const _prefKey = 'show_over_lock_screen';

  Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(_prefKey) ?? false;
    if (!saved) return false;
    return await Permission.systemAlertWindow.isGranted;
  }

  /// Re-applies the saved choice to the Activity (call on app start).
  Future<void> applySaved() async => _apply(await isEnabled());

  /// Turning it on requests "Display over other apps" (SYSTEM_ALERT_WINDOW)
  /// so the app can appear over the lock screen; returns whether enabled.
  Future<bool> setEnabled(bool value) async {
    if (value && !await Permission.systemAlertWindow.isGranted) {
      final sw = Stopwatch()..start();
      final status = await Permission.systemAlertWindow.request();
      sw.stop();
      if (!status.isGranted) {
        if (sw.elapsedMilliseconds < 400) {
          await openAppSettings();
        }
        if (!await Permission.systemAlertWindow.isGranted) return false;
      }
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefKey, value);
    await _apply(value);
    return true;
  }

  Future<void> _apply(bool on) async {
    try {
      await _channel.invokeMethod('setShowOnLock', {'enabled': on});
    } catch (_) {}
  }
}
