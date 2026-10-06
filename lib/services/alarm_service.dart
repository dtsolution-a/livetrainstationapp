import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import '../services/api_service.dart';
import '../services/gps_tracking_service.dart';
import '../models/live_status.dart';

import 'dart:io' show Platform;

/// Best-effort fetch of the train's current position: tries the live API
/// first, and if that fails (no internet, server unreachable — exactly the
/// "in a tunnel with no signal" case the destination alarm exists for),
/// falls back to matching a GPS fix against the route snapshot cached when
/// the alarm was set. Returns null if neither source works.
Future<LiveStatus?> _resolveLiveStatus(
    String trainNo, String trainDate, SharedPreferences prefs) async {
  try {
    final api = ApiService()..currentLang = prefs.getString('app_lang') ?? 'en';
    return await api.trackTrain(trainNo, trainDate);
  } catch (_) {
    final cachedRouteRaw = prefs.getString('alarm_route_cache');
    if (cachedRouteRaw == null) return null;
    try {
      final cachedRoute = LiveStatus.fromJson(
          json.decode(cachedRouteRaw) as Map<String, dynamic>);
      final gps = GpsTrackingService();
      final position = await gps.getCurrentPosition();
      if (position == null) return null;
      final estimate = await gps.estimate(cachedRoute, position);
      return estimate?.liveStatus;
    } catch (_) {
      return null;
    }
  }
}

/// Returns the smart polling interval based on remaining distance.
/// The closer the train is to the destination, the more frequently we poll
/// so we don't miss the alarm trigger window.
Duration _smartPollingInterval(double remainingKm) {
  if (remainingKm > 50) return const Duration(minutes: 3);
  if (remainingKm > 20) return const Duration(seconds: 90);
  if (remainingKm > 10) return const Duration(seconds: 60);
  if (remainingKm > 5)  return const Duration(seconds: 30);
  return const Duration(seconds: 15); // <= 5km (or 10km basically) — maximum accuracy
}

/// Text for notifications posted from the alarm's background isolate. That
/// isolate has no BuildContext or EasyLocalization, so it picks the language
/// the UI last saved to SharedPreferences ('app_lang') and uses this table.
class BgStrings {
  const BgStrings(this.lang);
  final String lang;
  bool get _hi => lang == 'hi';

  String get title => _hi ? 'स्मार्ट मंज़िल अलार्म' : 'Smart Destination Alarm';
  String get titleGps =>
      _hi ? 'स्मार्ट मंज़िल अलार्म (GPS · ऑफ़लाइन)' : 'Smart Destination Alarm (GPS · offline)';
  String get noData => _hi
      ? 'ट्रैकिंग रुकी है (नेटवर्क और GPS दोनों नहीं मिले)। दोबारा कोशिश जारी है...'
      : 'Tracking paused (no network and no GPS fix). Retrying...';
  String get error =>
      _hi ? 'ट्रैकिंग रुकी है (त्रुटि)। दोबारा कोशिश होगी...' : 'Tracking paused (error). Will retry...';
  String get gpsTag => _hi ? ' (GPS अनुमान)' : ' (GPS estimate)';
  String get stopAction => _hi ? 'अलार्म बंद करें' : 'Stop Alarm';
  String get fireTitle => _hi ? 'मंज़िल पास आ रही है! 🚨' : 'Destination Approaching! 🚨';

  String progress(String trainNo, String dest, double km, bool gps) => _hi
      ? 'ट्रेन $trainNo → $dest: ${km.toStringAsFixed(1)} किमी बाकी${gps ? gpsTag : ''}'
      : 'Train $trainNo → $dest: ${km.toStringAsFixed(1)} km remaining${gps ? gpsTag : ''}';

  String fireBody(String station, double km, bool gps) => _hi
      ? 'आपका स्टेशन $station सिर्फ़ ${km.toStringAsFixed(1)} किमी दूर है!${gps ? gpsTag : ''}'
      : 'Your stop $station is only ${km.toStringAsFixed(1)} km away!${gps ? gpsTag : ''}';
}

/// Background service isolate entry point.
/// IMPORTANT: This runs in a completely separate Dart isolate.
/// Do NOT use singletons or in-memory state from the main isolate here.
/// All state must go through SharedPreferences or service events.
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final FlutterLocalNotificationsPlugin notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Initialize notifications inside the background isolate
  const AndroidInitializationSettings androidSettings =
      AndroidInitializationSettings('@drawable/ic_bg_service_small');
  await notificationsPlugin.initialize(
    settings: const InitializationSettings(android: androidSettings),
  );

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((_) => service.setAsForegroundService());
    service.on('setAsBackground').listen((_) => service.setAsBackgroundService());
  }

  final AudioPlayer bgAudioPlayer = AudioPlayer();
  bool isRinging = false;

  service.on('stopService').listen((_) async {
    await bgAudioPlayer.stop();
    Vibration.cancel();
    service.stopSelf();
  });

  // ── Smart polling loop ──────────────────────────────────────────────────
  // Instead of a fixed-period Timer.periodic, we use a self-rescheduling
  // approach so the interval can shrink as the train approaches the
  // destination for maximum alarm accuracy.

  late Future<void> Function() runPollingCycle;

  Timer? pollingTimer;

  Future<void> scheduleNext(Duration interval) async {
    pollingTimer?.cancel();
    pollingTimer = Timer(interval, () {
      runPollingCycle();
    });
  }

  var bg = const BgStrings('en');

  runPollingCycle = () async {
    if (service is! AndroidServiceInstance) return;
    if (!await service.isForegroundService()) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      bg = BgStrings(prefs.getString('app_lang') ?? 'en');
      final trainNo = prefs.getString('alarm_train_no');
      final trainDate = prefs.getString('alarm_train_date');
      final destCode = prefs.getString('alarm_dest_code');
      final triggerDistance = prefs.getDouble('alarm_trigger_distance');

      if (trainNo == null || destCode == null || triggerDistance == null) {
        // Alarm was cancelled externally — stop the service cleanly.
        service.stopSelf();
        return;
      }

      // Safety: stop after 30 hours (no Indian journey runs this long).
      final startedAt = prefs.getInt('alarm_started_at');
      if (startedAt != null &&
          DateTime.now().millisecondsSinceEpoch - startedAt >
              const Duration(hours: 30).inMilliseconds) {
        await _clearAlarmPrefs(prefs);
        service.stopSelf();
        return;
      }

      // Fetch live status (API first, GPS fallback if offline).
      final liveStatus =
          await _resolveLiveStatus(trainNo, trainDate ?? '', prefs);

      if (liveStatus == null) {
        // No data — show "retrying" notification and keep the same interval.
        await notificationsPlugin.show(
          id: 888,
          title: bg.title,
          body: bg.noData,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'destination_alarm_channel',
              'Destination Alarm',
              icon: 'ic_bg_service_small',
              color: Color(0xFF34908B),
              ongoing: true,
              playSound: false,
            ),
          ),
        );
        // Retry after 40 seconds regardless of distance (we don't know it).
        await scheduleNext(const Duration(seconds: 40));
        return;
      }

      final isGpsEstimate = liveStatus.statusNote == 'GPS estimate (offline)';

      // Find destination station in route.
      RouteStation? destStation;
      for (final s in liveStatus.route) {
        if (s.stationCode == destCode) {
          destStation = s;
          break;
        }
      }

      final hasCurrentStation = liveStatus.route
          .any((s) => s.stationCode == liveStatus.currentLocation.stationCode);

      if (destStation != null && hasCurrentStation) {
        final double remainingKm =
            GpsTrackingService().distanceRemainingKm(liveStatus, destCode);

        // Update persistent foreground notification.
        await notificationsPlugin.show(
          id: 888,
          title: isGpsEstimate ? bg.titleGps : bg.title,
          body: bg.progress(trainNo, destStation.stationName, remainingKm, isGpsEstimate),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'destination_alarm_channel',
              'Destination Alarm',
              icon: 'ic_bg_service_small',
              color: Color(0xFF34908B),
              ongoing: true,
              playSound: false,
            ),
          ),
        );

        // ── TRIGGER check ─────────────────────────────────────────────────
        if (remainingKm <= triggerDistance && remainingKm > 0) {
          if (!isRinging) {
            isRinging = true;
            await bgAudioPlayer.setReleaseMode(ReleaseMode.loop);
            try {
              await bgAudioPlayer.play(AssetSource('audio/alarm.wav'));
            } catch (_) {}
            
            final hasVib = await Vibration.hasVibrator();
            if (hasVib == true) {
              Vibration.vibrate(pattern: [500, 1000, 500, 1000], repeat: 1);
            }

            await triggerFullScreenAlarm(
              notificationsPlugin,
              destStation.stationName,
              remainingKm,
              isGpsEstimate,
              trainNo: trainNo,
              date: trainDate ?? '',
              destCode: destCode,
              strings: bg,
            );
            // Clear alarm state directly in prefs (safe from background isolate).
            await _clearAlarmPrefs(prefs);
          }
          // Do NOT stopSelf() here. Keep the isolate alive so the audio keeps playing
          // until the user dismisses the alarm (which sends 'stopService' event).
          return;
        }

        // Train already passed the destination.
        if (remainingKm <= 0 ||
            (liveStatus.currentLocation.status == 'arrived' &&
                liveStatus.currentLocation.stationCode == destCode)) {
          await _clearAlarmPrefs(prefs);
          service.stopSelf();
          return;
        }

        // Schedule next poll based on remaining distance.
        await scheduleNext(_smartPollingInterval(remainingKm));
      } else {
        // Route / current station not resolved — retry in 40s.
        await scheduleNext(const Duration(seconds: 40));
      }
    } catch (e) {
      await notificationsPlugin.show(
        id: 888,
        title: bg.title,
        body: bg.error,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'destination_alarm_channel',
            'Destination Alarm',
            icon: 'ic_bg_service_small',
            color: Color(0xFF34908B),
            ongoing: true,
            playSound: false,
          ),
        ),
      );
      // On any unexpected error, retry in 40 seconds.
      await scheduleNext(const Duration(seconds: 40));
    }
  };

  // Kick off the first cycle immediately.
  await runPollingCycle();
}

/// Clears every SharedPreferences key owned by the alarm system.
/// Call this from the background isolate directly (don't use AlarmService
/// singleton which lives in the main isolate).
Future<void> _clearAlarmPrefs(SharedPreferences prefs) async {
  await prefs.remove('alarm_train_no');
  await prefs.remove('alarm_train_date');
  await prefs.remove('alarm_dest_code');
  await prefs.remove('alarm_dest_name');
  await prefs.remove('alarm_trigger_distance');
  await prefs.remove('alarm_route_cache');
  await prefs.remove('alarm_started_at');
}

Future<void> triggerFullScreenAlarm(
  FlutterLocalNotificationsPlugin plugin,
  String stationName,
  double distance,
  bool isGpsEstimate, {
  required String trainNo,
  required String date,
  required String destCode,
  BgStrings strings = const BgStrings('en'),
}) async {
  final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'full_screen_alarm_channel',
    'Full Screen Alarms',
    channelDescription: 'Used for critical destination alarms',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    playSound: true,
    enableVibration: true,
    actions: <AndroidNotificationAction>[
      AndroidNotificationAction(
        'stop_alarm',
        strings.stopAction,
        cancelNotification: true,
        showsUserInterface: false,
      ),
    ],
  );

  await plugin.show(
    id: 999,
    title: strings.fireTitle,
    body: strings.fireBody(stationName, distance, isGpsEstimate),
    notificationDetails: NotificationDetails(android: androidDetails),
    payload: 'ALARM_${json.encode({
      'station': stationName,
      'distance': distance,
      'gps': isGpsEstimate,
      'trainNo': trainNo,
      'date': date,
      'destCode': destCode,
    })}',
  );
}

class AlarmService {
  Future<void> initializeService() async {
    final service = FlutterBackgroundService();

    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'destination_alarm_channel',
      'Destination Alarm',
      description: 'Used for tracking your train destination',
      importance: Importance.low,
    );

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
        FlutterLocalNotificationsPlugin();

    if (Platform.isAndroid) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);

      const AndroidNotificationChannel fullScreenChannel =
          AndroidNotificationChannel(
        'full_screen_alarm_channel',
        'Full Screen Alarms',
        description: 'Used for critical destination alarms',
        importance: Importance.max,
      );
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(fullScreenChannel);
    }

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'destination_alarm_channel',
        initialNotificationTitle: 'Smart Destination Alarm',
        initialNotificationContent: 'Starting...',
        foregroundServiceNotificationId: 888,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStart,
      ),
    );
  }

  Future<void> startAlarm(
    String trainNo,
    String date,
    String destCode,
    double triggerDistance, {
    String? destStationName,
    LiveStatus? routeSnapshot,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alarm_train_no', trainNo);
    await prefs.setString('alarm_train_date', date);
    await prefs.setString('alarm_dest_code', destCode);
    await prefs.setDouble('alarm_trigger_distance', triggerDistance);
    await prefs.setInt(
        'alarm_started_at', DateTime.now().millisecondsSinceEpoch);
    if (destStationName != null) {
      await prefs.setString('alarm_dest_name', destStationName);
    }
    // Cache the route so the background isolate can estimate position via
    // GPS if the live API is unreachable (offline / no signal).
    if (routeSnapshot != null) {
      await prefs.setString(
          'alarm_route_cache', json.encode(routeSnapshot.toJson()));
    }

    final service = FlutterBackgroundService();
    final isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  /// Clears every prefs key an alarm can write and stops the background
  /// service. This is the *only* place that should clear alarm state from
  /// the main isolate — don't call prefs.remove() inline elsewhere.
  Future<void> stopAlarm() async {
    final prefs = await SharedPreferences.getInstance();
    await _clearAlarmPrefs(prefs);

    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }
}

class NavigationService {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}
