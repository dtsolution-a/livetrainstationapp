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
    return prefs.getBool(_prefKey) ?? false;
  }

  /// Re-applies the saved choice to the Activity (call on app start).
  Future<void> applySaved() async => _apply(await isEnabled());

  /// Turning it on needs "Allow all the time" location so the app can keep
  /// tracking while the screen is off; returns whether the change took effect.
  Future<bool> setEnabled(bool value) async {
    if (value && !await Permission.locationAlways.isGranted) {
      if (!await Permission.location.isGranted) {
        if (!(await Permission.location.request()).isGranted) return false;
      }
      if (!(await Permission.locationAlways.request()).isGranted) return false;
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
