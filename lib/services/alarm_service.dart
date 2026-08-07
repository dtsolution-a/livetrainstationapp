import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../models/live_status.dart';

import 'dart:io' show Platform;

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

          // Fetch Live Status
          final api = ApiService();
          final liveStatus = await api.trackTrain(trainNo, trainDate ?? '');

          // Calculate remaining distance
          RouteStation? destStation;
          RouteStation? currentStation;
          
          for (var s in liveStatus.route) {
            if (s.stationCode == destCode) destStation = s;
            if (s.stationCode == liveStatus.currentLocation.stationCode) currentStation = s;
          }

          if (destStation != null && currentStation != null) {
            final double remainingDistance = (destStation.distance - currentStation.distance).toDouble();

            flutterLocalNotificationsPlugin.show(
              id: 888,
              title: 'Smart Destination Alarm',
              body: 'Tracking train $trainNo. ${remainingDistance.toStringAsFixed(1)} km to $destCode',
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
              triggerFullScreenAlarm(flutterLocalNotificationsPlugin, destStation.stationName, remainingDistance);
              
              // Clear alarm so it doesn't trigger repeatedly
              prefs.remove('alarm_train_no');
              service.stopSelf();
            } else if (remainingDistance <= 0 || (liveStatus.currentLocation.status == 'arrived' && liveStatus.currentLocation.stationCode == destCode)) {
               // Reached
               prefs.remove('alarm_train_no');
               service.stopSelf();
            }
          }
        } catch (e) {
           flutterLocalNotificationsPlugin.show(
              id: 888,
              title: 'Smart Destination Alarm',
              body: 'Tracking paused (Network error). Will retry...',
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

Future<void> triggerFullScreenAlarm(FlutterLocalNotificationsPlugin plugin, String stationName, double distance) async {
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
    body: 'Your stop $stationName is only ${distance.toStringAsFixed(1)} km away!',
    notificationDetails: platformChannelSpecifics,
    payload: 'ALARM_${stationName}_$distance',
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

  Future<void> startAlarm(String trainNo, String date, String destCode, double triggerDistance) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('alarm_train_no', trainNo);
    await prefs.setString('alarm_train_date', date);
    await prefs.setString('alarm_dest_code', destCode);
    await prefs.setDouble('alarm_trigger_distance', triggerDistance);

    final service = FlutterBackgroundService();
    var isRunning = await service.isRunning();
    if (!isRunning) {
      await service.startService();
    }
  }

  Future<void> stopAlarm() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('alarm_train_no');
    await prefs.remove('alarm_train_date');
    await prefs.remove('alarm_dest_code');
    await prefs.remove('alarm_trigger_distance');

    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }
}

class NavigationService {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}
