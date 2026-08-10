import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/gps_tracking_service.dart';
import '../models/live_status.dart';

import 'dart:io' show Platform;

/// Best-effort fetch of the train's current position: tries the live API
/// first, and if that fails (no internet, server unreachable — exactly the
/// "in a tunnel with no signal" case the destination alarm exists for),
/// falls back to matching a GPS fix against the route snapshot cached when
/// the alarm was set. Returns null if neither source works.
Future<LiveStatus?> _resolveLiveStatus(String trainNo, String trainDate, SharedPreferences prefs) async {
  try {
    final api = ApiService();
    return await api.trackTrain(trainNo, trainDate);
  } catch (_) {
    final cachedRouteRaw = prefs.getString('alarm_route_cache');
    if (cachedRouteRaw == null) return null;
    try {
      final cachedRoute = LiveStatus.fromJson(json.decode(cachedRouteRaw) as Map<String, dynamic>);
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

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  
  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });

    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  // Track state
  Timer.periodic(const Duration(seconds: 45), (timer) async {
    if (service is AndroidServiceInstance) {
      if (await service.isForegroundService()) {
        try {
          final prefs = await SharedPreferences.getInstance();
          final trainNo = prefs.getString('alarm_train_no');
          final trainDate = prefs.getString('alarm_train_date');
          final destCode = prefs.getString('alarm_dest_code');
          final triggerDistance = prefs.getDouble('alarm_trigger_distance');

          if (trainNo == null || destCode == null || triggerDistance == null) {
            return; // No alarm configured
          }

          // Safety net against a phantom "active forever" alarm (e.g. the
          // train never reports 'arrived' due to a data gap). No Indian
          // rail journey runs anywhere near 30h; past that, something's
          // wrong and holding the alarm open serves no one.
          final startedAt = prefs.getInt('alarm_started_at');
          if (startedAt != null &&
              DateTime.now().millisecondsSinceEpoch - startedAt > const Duration(hours: 30).inMilliseconds) {
            await AlarmService().stopAlarm();
            service.stopSelf();
            return;
          }

          // Fetch Live Status: live API first, GPS-matched fallback if
          // that fails (offline / no signal).
          final liveStatus = await _resolveLiveStatus(trainNo, trainDate ?? '', prefs);
          if (liveStatus == null) {
            throw ApiException('No live data and no GPS fallback available.');
          }
          final isGpsEstimate = liveStatus.statusNote == 'GPS estimate (offline)';

          // Calculate remaining distance. Uses segmentProgress (not just
          // the flat station-to-station km marker) so a train mid-way
          // between two stops reports an accurate remaining distance
          // instead of rounding up to the whole previous segment.
          RouteStation? destStation;
          for (var s in liveStatus.route) {
            if (s.stationCode == destCode) destStation = s;
          }
          final hasCurrentStation =
              liveStatus.route.any((s) => s.stationCode == liveStatus.currentLocation.stationCode);

          if (destStation != null && hasCurrentStation) {
            final double remainingDistance = GpsTrackingService().distanceRemainingKm(liveStatus, destCode);

            flutterLocalNotificationsPlugin.show(
              id: 888,
              title: isGpsEstimate ? 'Smart Destination Alarm (GPS · offline)' : 'Smart Destination Alarm',
              body: 'Tracking train $trainNo. ${remainingDistance.toStringAsFixed(1)} km to $destCode'
                  '${isGpsEstimate ? ' (GPS estimate)' : ''}',
              notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                  'destination_alarm_channel',
                  'Destination Alarm',
                  icon: 'ic_bg_service_small',
                  ongoing: true,
                  playSound: false,
                ),
              ),
            );

            if (remainingDistance <= triggerDistance && remainingDistance > 0) {
              // TRIGGER FULL SCREEN ALARM
              triggerFullScreenAlarm(
                flutterLocalNotificationsPlugin,
                destStation.stationName,
                remainingDistance,
                isGpsEstimate,
                trainNo: trainNo,
                date: trainDate ?? '',
                destCode: destCode,
              );

              // Clear alarm (single writer: AlarmService owns every prefs
              // key involved, so nothing is left stale) so it doesn't
              // trigger repeatedly.
              await AlarmService().stopAlarm();
              service.stopSelf();
            } else if (remainingDistance <= 0 || (liveStatus.currentLocation.status == 'arrived' && liveStatus.currentLocation.stationCode == destCode)) {
               // Reached
               await AlarmService().stopAlarm();
               service.stopSelf();
            }
          }
        } catch (e) {
           flutterLocalNotificationsPlugin.show(
              id: 888,
              title: 'Smart Destination Alarm',
              body: 'Tracking paused (no network and no GPS fix yet). Will retry...',
              notificationDetails: const NotificationDetails(
                android: AndroidNotificationDetails(
                  'destination_alarm_channel',
                  'Destination Alarm',
                  icon: 'ic_bg_service_small',
                  ongoing: true,
                  playSound: false,
                ),
              ),
            );
        }
      }
    }
  });
}

Future<void> triggerFullScreenAlarm(
  FlutterLocalNotificationsPlugin plugin,
  String stationName,
  double distance,
  bool isGpsEstimate, {
  required String trainNo,
  required String date,
  required String destCode,
}) async {
  const AndroidNotificationDetails androidPlatformChannelSpecifics =
      AndroidNotificationDetails(
    'full_screen_alarm_channel',
    'Full Screen Alarms',
    channelDescription: 'Used for critical destination alarms',
    importance: Importance.max,
    priority: Priority.max,
    fullScreenIntent: true,
    playSound: true,
    enableVibration: true,
  );
  
  const NotificationDetails platformChannelSpecifics =
      NotificationDetails(android: androidPlatformChannelSpecifics);

  await plugin.show(
    id: 999,
    title: 'Destination Approaching!',
    body: 'Your stop $stationName is only ${distance.toStringAsFixed(1)} km away!'
        '${isGpsEstimate ? ' (GPS estimate)' : ''}',
    notificationDetails: platformChannelSpecifics,
    // JSON-encoded rather than delimiter-joined: station names can contain
    // arbitrary characters, so naive '_'-splitting (the previous approach)
    // was one bad station name away from silently mis-parsing.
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

    final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

    if (Platform.isAndroid) {
        await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(channel);
        
        const AndroidNotificationChannel fullScreenChannel = AndroidNotificationChannel(
          'full_screen_alarm_channel', 
          'Full Screen Alarms', 
          description: 'Used for critical destination alarms', 
          importance: Importance.max,
        );
        await flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(fullScreenChannel);
    }

    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'destination_alarm_channel',
        initialNotificationTitle: 'Smart Destination Alarm',
        initialNotificationContent: 'Initializing...',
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
    await prefs.setInt('alarm_started_at', DateTime.now().millisecondsSinceEpoch);
    if (destStationName != null) {
      await prefs.setString('alarm_dest_name', destStationName);
    }
    // Cache the route (station list + distances) so the background isolate
    // can still estimate position via GPS if the live API is unreachable.
    if (routeSnapshot != null) {
      await prefs.setString('alarm_route_cache', json.encode(routeSnapshot.toJson()));
    }

    final service = FlutterBackgroundService();
    var isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  /// Clears every prefs key an alarm can write. This is the *only* place
  /// that should ever remove alarm state — call this rather than
  /// `prefs.remove('alarm_train_no')` inline anywhere else, or keys drift
  /// out of sync (this was a real bug: the trigger screen used to clear
  /// just one key and leave the rest behind for the next alarm to trip on).
  Future<void> stopAlarm() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('alarm_train_no');
    await prefs.remove('alarm_train_date');
    await prefs.remove('alarm_dest_code');
    await prefs.remove('alarm_dest_name');
    await prefs.remove('alarm_trigger_distance');
    await prefs.remove('alarm_route_cache');
    await prefs.remove('alarm_started_at');

    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }
}

class NavigationService {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}
