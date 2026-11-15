import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'theme/app_theme.dart';
import 'services/api_service.dart';
import 'services/history_service.dart';
import 'services/profile_service.dart';
import 'services/route_cache_service.dart';
import 'services/gps_tracking_service.dart';
import 'services/lock_screen_service.dart';
import 'providers/pnr_provider.dart';
import 'providers/live_tracking_provider.dart';
import 'providers/search_provider.dart';
import 'providers/alarm_provider.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:easy_localization/easy_localization.dart';
import 'screens/onboarding_screen.dart';
import 'providers/theme_provider.dart';
import 'services/alarm_service.dart';
import 'services/station_lookup_service.dart';
import 'screens/alarm_trigger_screen.dart';
import 'screens/splash_screen.dart';
import 'utils/app_languages.dart';
import 'services/deep_link_service.dart';
import 'utils/name_localizer.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

String? pendingAlarmPayload;

void handleNotificationPayload(String? payload) {
  if (payload != null && payload.startsWith('ALARM_')) {
    if (NavigationService.navigatorKey.currentState != null) {
      try {
        final data = jsonDecode(payload.substring('ALARM_'.length)) as Map<String, dynamic>;
        NavigationService.navigatorKey.currentState!.push(
          MaterialPageRoute(builder: (_) => AlarmTriggerScreen(
            stationName: data['station']?.toString() ?? '',
            distance: (data['distance'] as num?)?.toDouble() ?? 0.0,
            isGpsEstimate: data['gps'] == true,
            trainNo: data['trainNo']?.toString(),
            date: data['date']?.toString(),
            destCode: data['destCode']?.toString(),
          )),
        );
      } catch (_) {
        // Malformed/legacy payload: don't crash.
      }
    } else {
      pendingAlarmPayload = payload;
    }
  }
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse notificationResponse) {
  if (notificationResponse.actionId == 'stop_alarm') {
    AlarmService().stopAlarm();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  await EasyLocalization.ensureInitialized();

  // Initialize Hive
  await Hive.initFlutter();
  await Hive.openBox('pnr_history');
  await Hive.openBox('train_history');
  await Hive.openBox('station_history');
  await Hive.openBox('route_history');
  await Hive.openBox('route_cache');

  // Initialize Google Mobile Ads SDK (non-blocking / fault-tolerant)
  try {
    await MobileAds.instance.initialize();
  } catch (e) {
    debugPrint('MobileAds init error: $e');
  }

  final hasOnboarded = await ProfileService().hasOnboarded();

  try {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@drawable/ic_bg_service_small');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.actionId == 'stop_alarm') {
          AlarmService().stopAlarm();
        } else {
          handleNotificationPayload(response.payload);
        }
      },
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final NotificationAppLaunchDetails? launchDetails =
        await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      handleNotificationPayload(launchDetails?.notificationResponse?.payload);
    }
  } catch (e) {
    debugPrint('Notifications init error: $e');
  }

  try {
    await AlarmService().initializeService();
  } catch (e) {
    debugPrint('AlarmService init error: $e');
  }

  await DeepLinkService.instance.init();

  runApp(
    EasyLocalization(
      supportedLocales: AppLanguages.supportedLocales,
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      child: MultiProvider(
        providers: [
          Provider<ApiService>(create: (_) => ApiService()),
          Provider<HistoryService>(create: (_) => HistoryService()),
          Provider<RouteCacheService>(create: (_) => RouteCacheService()),
          Provider<GpsTrackingService>(create: (_) => GpsTrackingService()),
          Provider<AlarmService>(create: (_) => AlarmService()),
          ChangeNotifierProvider<AlarmProvider>(create: (ctx) => AlarmProvider(ctx.read<AlarmService>())),
          ChangeNotifierProxyProvider<ApiService, PnrProvider>(
            create: (ctx) => PnrProvider(ctx.read<ApiService>(), ctx.read<HistoryService>()),
            update: (ctx, api, previous) => previous ?? PnrProvider(api, ctx.read<HistoryService>()),
          ),
          ChangeNotifierProxyProvider<ApiService, LiveTrackingProvider>(
            create: (ctx) => LiveTrackingProvider(
              ctx.read<ApiService>(),
              ctx.read<HistoryService>(),
              ctx.read<RouteCacheService>(),
              ctx.read<GpsTrackingService>(),
            ),
            update: (ctx, api, previous) => previous ??
                LiveTrackingProvider(
                  api,
                  ctx.read<HistoryService>(),
                  ctx.read<RouteCacheService>(),
                  ctx.read<GpsTrackingService>(),
                ),
          ),
          ChangeNotifierProxyProvider<ApiService, SearchProvider>(
            create: (ctx) => SearchProvider(ctx.read<ApiService>(), ctx.read<HistoryService>()),
            update: (ctx, api, previous) => previous ?? SearchProvider(api, ctx.read<HistoryService>()),
          ),
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ],
        child: RailSathiApp(startOnboarded: hasOnboarded),
      ),
    ),
  );
}

class RailSathiApp extends StatefulWidget {
  final bool startOnboarded;

  const RailSathiApp({super.key, required this.startOnboarded});

  @override
  State<RailSathiApp> createState() => _RailSathiAppState();
}

class _RailSathiAppState extends State<RailSathiApp> {
  late bool _onboarded = widget.startOnboarded;
  String? _syncedLang;

  @override
  void initState() {
    super.initState();
    _requestPermissionsOnStartup();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLanguage(context.locale.languageCode);
  }

  /// Single place where the UI language reaches everything that isn't a
  /// widget: the API client (so the proxy returns Hindi station/train names),
  /// and the alarm's background isolate (no BuildContext there, so it reads
  /// the language from SharedPreferences).
  void _syncLanguage(String lang) {
    if (_syncedLang == lang) return;
    final previous = _syncedLang;
    _syncedLang = lang;

    context.read<ApiService>().currentLang = lang;
    NameLocalizer.lang = lang;
    StationLookupService.instance.preload(lang);
    SharedPreferences.getInstance().then((p) => p.setString('app_lang', lang));

    if (previous != null) {
      // Results already on screen/in memory were fetched in the old language.
      // Dropping them forces the next view to refetch rather than show a mix.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<LiveTrackingProvider>()
          ..clearLive()
          ..clearHistory();
        context.read<PnrProvider>().clear();
        context.read<SearchProvider>().clearSearch();
      });
    }
  }

  Future<void> _requestPermissionsOnStartup() async {
    // Permissions (location, overlay, notification) are requested contextually
    // when the user accesses those features, not on app startup.
    await LockScreenService.instance.applySaved();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;
    return MaterialApp(
      title: 'app_title'.tr(),
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.getLightTheme(context.locale.languageCode),
      darkTheme: AppTheme.getDarkTheme(context.locale.languageCode),
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      navigatorKey: NavigationService.navigatorKey,
      home: SplashScreen(startOnboarded: _onboarded),
    );
  }
}
