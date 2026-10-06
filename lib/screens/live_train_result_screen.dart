import 'package:easy_localization/easy_localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'coach_position_screen.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../models/live_status.dart';
import '../providers/alarm_provider.dart';
import '../providers/live_tracking_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/status_timeline.dart';
import '../widgets/ad_placeholder.dart';
import '../widgets/alarm_setup_sheet.dart';
import '../widgets/active_alarm_info_sheet.dart';
import '../utils/time_formatter.dart';
import 'package:simple_pip_mode/simple_pip.dart';
import 'package:simple_pip_mode/pip_widget.dart';
import '../widgets/train_pip_map_widget.dart';
import 'alarm_trigger_screen.dart';

class LiveTrainResultScreen extends StatefulWidget {
  final LiveStatus initialData;
  final String trainNumber;
  final String date;
  final String? boardStationCode;
  final String? destStationCode;
  final bool initialIsGpsEstimate;

  const LiveTrainResultScreen({
    super.key,
    required this.initialData,
    required this.trainNumber,
    required this.date,
    this.boardStationCode,
    this.destStationCode,
    this.initialIsGpsEstimate = false,
  });

  @override
  State<LiveTrainResultScreen> createState() => _LiveTrainResultScreenState();
}

class _LiveTrainResultScreenState extends State<LiveTrainResultScreen>
    with WidgetsBindingObserver {
  late LiveStatus _currentData;
  late bool _isGpsEstimate;
  bool _isRefreshing = false;
  bool _showExceptionBanner = true;
  bool _isCardExpanded = false;
  String _currentStatusText = 'Location unknown';
  final GlobalKey<StatusTimelineState> _timelineKey =
      GlobalKey<StatusTimelineState>();

  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _currentData = widget.initialData;
    _isGpsEstimate = widget.initialIsGpsEstimate;
    WidgetsBinding.instance.addObserver(this);
    _scheduleNextRefresh();
    WakelockPlus.enable();
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh immediately and re-schedule polling when app comes to foreground.
      _handleRefresh(silent: false);
      _scheduleNextRefresh();
      WakelockPlus.enable();
    } else if (state == AppLifecycleState.paused) {
      WakelockPlus.disable();
      // Cancel UI polling while in background (background service handles it).
      _autoRefreshTimer?.cancel();
    }
  }

  /// Returns the smart polling interval based on how soon the alarm will fire.
  /// If an alarm is active, we poll faster as the train approaches the target.
  Duration _computePollingInterval() {
    final alarm = context.read<AlarmProvider>();

    // No alarm — standard 30-second live refresh.
    if (!alarm.isActive ||
        alarm.trainNo != widget.trainNumber ||
        alarm.destCode == null) {
      return const Duration(seconds: 30);
    }

    // Alarm active for this train — compute remaining km to alarm destination.
    final destCode = alarm.destCode!;
    final remainingKm =
        _remainingKmToStation(destCode);

    if (remainingKm == null) return const Duration(seconds: 30);

    // Smart adaptive intervals:
    if (remainingKm > 50) return const Duration(minutes: 3);
    if (remainingKm > 20) return const Duration(seconds: 90);
    if (remainingKm > 10) return const Duration(seconds: 60);
    if (remainingKm > 5)  return const Duration(seconds: 30);
    return const Duration(seconds: 15); // <= 5 km (or 10 km basically) — maximum accuracy
  }

  /// Computes remaining km from current train position to a given station code.
  double? _remainingKmToStation(String stationCode) {
    final route = _currentData.route;
    final destIdx = route.indexWhere((s) => s.stationCode == stationCode);
    final curIdx = route.indexWhere(
        (s) => s.stationCode == _currentData.currentLocation.stationCode);
    if (destIdx == -1 || curIdx == -1) return null;

    double currentDist = route[curIdx].distance.toDouble();
    if (curIdx < route.length - 1) {
      final next = route[curIdx + 1];
      currentDist += (next.distance - route[curIdx].distance) *
          _currentData.currentLocation.segmentProgress;
    }
    return (route[destIdx].distance - currentDist).clamp(0.0, double.infinity);
  }

  /// Schedules the next auto-refresh using the smart interval, then after
  /// each refresh re-schedules with the updated interval (so it adapts in
  /// real-time as the train moves closer).
  void _scheduleNextRefresh() {
    _autoRefreshTimer?.cancel();
    final interval = _computePollingInterval();
    _autoRefreshTimer = Timer(interval, () async {
      await _handleRefresh(silent: true);
      // Re-schedule with the freshly computed interval after the refresh.
      if (mounted) _scheduleNextRefresh();
    });
  }

  Future<void> _handleRefresh({bool silent = false}) async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);

    final provider = context.read<LiveTrackingProvider>();
    final freshData =
        await provider.trackTrain(widget.trainNumber, widget.date);

    if (mounted) {
      if (freshData != null) {
        setState(() {
          _currentData = freshData;
          _isGpsEstimate = provider.isGpsEstimate;
        });
        _checkForegroundAlarm();
      }
      setState(() => _isRefreshing = false);

      // Only scroll + show tooltip on manual refresh.
      if (!silent) {
        _timelineKey.currentState?.showRefreshTooltip();
      }
    }
  }

  void _checkForegroundAlarm() {
    final alarm = context.read<AlarmProvider>();
    if (!alarm.isActive || alarm.trainNo != widget.trainNumber || alarm.destCode == null) return;
    
    final remainingKm = _remainingKmToStation(alarm.destCode!);
    if (remainingKm != null && remainingKm <= (alarm.triggerDistance ?? 0.0) && remainingKm > 0) {
      Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          pageBuilder: (context, _, __) => AlarmTriggerScreen(
            stationName: alarm.destName ?? alarm.destCode!,
            distance: remainingKm,
            isGpsEstimate: _isGpsEstimate,
            trainNo: widget.trainNumber,
            date: widget.date,
            destCode: alarm.destCode,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    }
  }

  String _formatDelay(int minutes) {
    if (minutes <= 0) return 'ON TIME';
    if (minutes < 60) return '${minutes}M LATE';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return '${h}H ${m}M LATE';
  }

  String _formatLastUpdate(String timeIso) {
    if (timeIso.isEmpty) return 'unknown';
    try {
      final dt = DateTime.parse(timeIso).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1) return 'updated_just_now'.tr();
      if (diff.inMinutes < 60) return 'updated_m_ago'.tr(args: [diff.inMinutes.toString()]);
      if (diff.inHours < 24) return 'updated_h_ago'.tr(args: [diff.inHours.toString()]);
      return 'updated_date'.tr(args: ['${dt.day}/${dt.month}/${dt.year}']);
    } catch (_) {
      return timeIso;
    }
  }

  @override
  Widget build(BuildContext context) {
    const double adBannerHeight = 60.0;

    return PipWidget(
      pipBuilder: (context) => TrainPipMapWidget(
        liveStatus: _currentData,
        statusText: _currentStatusText,
      ),
      builder: (context) => Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildStickyHeader(context),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              color: const Color(0xFF30827E),
              child: _buildInfoCard(context),
            ),
            if (_currentData.exception != null && _showExceptionBanner)
                Container(
                  width: double.infinity,
                  color: Colors.red.shade700,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: Colors.white, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _currentData.exception!.message,
                          style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => setState(() => _showExceptionBanner = false),
                        child: const Icon(Icons.close_rounded, color: Colors.white, size: 20),
                      ),
                    ],
                  ),
                ),
              Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor.withOpacity(0.5)),
            _buildTimelineStickyHeader(context),
            Expanded(
              child: Stack(
                children: [
                  ListView(
                    padding: const EdgeInsets.only(
                      top: 16,
                      bottom: 24,
                      left: 16,
                      right: 16,
                    ),
                    children: [
                      StatusTimeline(
                        key: _timelineKey,
                        liveStatus: _currentData,
                        tooltipText: _currentStatusText,
                      ),
                      
                    ],
                  ),
                  if (_isRefreshing)
                    Positioned(
                      top: 16,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.1),
                                blurRadius: 4,
                              )
                            ],
                          ),
                          child: const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const SafeArea(
        child: AdPlaceholder(
          type: AdType.banner,
          height: 60,
        ),
      ),
    ));
  }

  void _showActiveAlarmSheet(BuildContext context, AlarmProvider alarm, double remainingKm) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => ActiveAlarmInfoSheet(
        destName: alarm.destName ?? alarm.destCode ?? '',
        remainingKm: remainingKm,
        triggerDistance: alarm.triggerDistance ?? 0.0,
        onCancel: () {
          alarm.cancel();
          Navigator.pop(ctx);
        },
      ),
    );
  }

  Widget _buildBottomAlarmSection(BuildContext context) {
    return Consumer<AlarmProvider>(
      builder: (context, alarm, child) {
        bool isActiveForThisTrain = alarm.isActive && alarm.trainNo == widget.trainNumber && alarm.destCode != null;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (isActiveForThisTrain) ...[
                FloatingActionButton.extended(
                  heroTag: 'set_alarm_fab',
                  onPressed: () {
                    final remainingToDest = _remainingKmToStation(alarm.destCode!);
                    if (remainingToDest != null) {
                      _showActiveAlarmSheet(context, alarm, remainingToDest);
                    }
                  },
                  icon: const Icon(Icons.alarm_on_rounded, color: Colors.black87),
                  label: const Text('Alarm Active', style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold)),
                  backgroundColor: Colors.amber, // Active color
                  elevation: 4,
                ),
              ] else ...[
                FloatingActionButton.extended(
                  heroTag: 'set_alarm_fab',
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => AlarmSetupSheet(
                        liveStatus: _currentData,
                        trainNumber: widget.trainNumber,
                        date: widget.date,
                      ),
                    );
                  },
                  icon: const Icon(Icons.alarm_add_rounded, color: Colors.white),
                  label: const Text('Set Alarm', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  elevation: 4,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildStickyHeader(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final fgColor = isDark ? AppTheme.darkBackground : Colors.white;

    return Container(
      padding: const EdgeInsets.fromLTRB(4, 10, 4, 10),
      color: theme.colorScheme.primary,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Padding(
              padding: const EdgeInsets.only(left: 8, right: 6, top: 4, bottom: 4),
              child: Icon(Icons.arrow_back, color: fgColor),
            ),
          ),
          Expanded(
            child: Text(
              '${_currentData.trainNumber} \u00B7 ${_currentData.trainName}',
              style: TextStyle(
                color: fgColor,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CoachPositionScreen(trainNumber: _currentData.trainNumber),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(Icons.airline_seat_recline_extra_rounded, color: fgColor, size: 22),
            ),
          ),
          GestureDetector(
            onTap: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => AlarmSetupSheet(
                  liveStatus: _currentData,
                  trainNumber: widget.trainNumber,
                  date: widget.date,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Icon(Icons.alarm_add_rounded, color: fgColor, size: 22),
            ),
          ),
          GestureDetector(
            onTap: () {
              final text = 'Track ${_currentData.trainNumber} \u00B7 ${_currentData.trainName} live on Live Train Station!\nCurrently: ${_currentStatusText}';
              Share.share(text);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
              child: Icon(Icons.share, color: fgColor, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineStickyHeader(BuildContext context) {
    final theme = Theme.of(context);
    
    // Find current station date
    DateTime? currentStationDate;
    final currentLoc = _currentData.currentLocation;
    final currentIndex = _currentData.route.indexWhere((s) => s.stationCode == currentLoc.stationCode);
    if (currentIndex != -1) {
      final currentStation = _currentData.route[currentIndex];
      final timeStr = currentStation.actualDeparture ?? currentStation.actualArrival ?? currentStation.scheduledDeparture ?? currentStation.scheduledArrival;
      if (timeStr != null && timeStr.isNotEmpty) {
        try {
          currentStationDate = DateTime.parse(timeStr).toLocal();
        } catch (_) {}
      }
    }

    String dateStr = '';
    final startDateStr = _currentData.date;
    if (startDateStr.isNotEmpty) {
      try {
        final startDt = DateTime.parse(startDateStr).toLocal();
        final displayDt = currentStationDate ?? startDt;

        // Calculate day of journey based on calendar day difference
        final startDateOnly = DateTime(startDt.year, startDt.month, startDt.day);
        final displayDateOnly = DateTime(displayDt.year, displayDt.month, displayDt.day);
        final dayDiff = displayDateOnly.difference(startDateOnly).inDays;
        final dayOfJourney = dayDiff >= 0 ? dayDiff + 1 : 1;
        
        final days = ['mon_short'.tr(), 'tue_short'.tr(), 'wed_short'.tr(), 'thu_short'.tr(), 'fri_short'.tr(), 'sat_short'.tr(), 'sun_short'.tr()];
        const months = [
          'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
          'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
        ];
        
        dateStr = 'Day $dayOfJourney - ${months[displayDt.month - 1]} ${displayDt.day}, ${days[displayDt.weekday - 1]}';
      } catch (_) {}
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.dark
            ? const Color(0xFF1E2A27)
            : const Color(0xFFE8F3F0),
        border: Border.symmetric(
          horizontal: BorderSide(
            color: theme.colorScheme.primary,
            width: 2,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 60,
            child: Text(
              'arrival'.tr(),
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ),
          Expanded(
            child: Text(
              dateStr,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          SizedBox(
            width: 60,
            child: Text(
              'departure'.tr(),
              textAlign: TextAlign.left,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: theme.textTheme.bodyMedium?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    final currentLoc = _currentData.currentLocation;

    int currentIndex = -1;
    if (currentLoc.stationCode.isNotEmpty) {
      currentIndex = _currentData.route
          .indexWhere((s) => s.stationCode == currentLoc.stationCode);
    }

    String statusText = 'Location unknown';
    bool isLate = false;
    String delayText = '';
    Color delayColor = AppTheme.statusConfirmed;
    
    int bIndex = widget.boardStationCode != null
        ? _currentData.route
            .indexWhere((s) => s.stationCode == widget.boardStationCode)
        : 0;
    int dIndex = widget.destStationCode != null
        ? _currentData.route
            .indexWhere((s) => s.stationCode == widget.destStationCode)
        : _currentData.route.length - 1;
    if (bIndex == -1) bIndex = 0;
    if (dIndex == -1) dIndex = _currentData.route.length - 1;
    
    final startStation = _currentData.route[bIndex];
    final destStation = _currentData.route[dIndex];

    if (currentIndex != -1) {
      final currentStation = _currentData.route[currentIndex];
      final nextStation = currentIndex < _currentData.route.length - 1
          ? _currentData.route[currentIndex + 1]
          : null;

      if (currentLoc.status == 'departed') {
        if (currentStation.stationCode == destStation.stationCode) {
          statusText = 'crossed_station'.tr(args: [destStation.stationName]);
        } else {
          statusText = 'departed_from'.tr(args: [currentStation.stationName]);
        }
      } else if (currentLoc.status == 'arrived' || currentLoc.status == 'at-station') {
        if (currentStation.stationCode == startStation.stationCode) {
          statusText = 'not_started_from'.tr(args: [currentStation.stationName]);
        } else if (currentStation.stationCode == destStation.stationCode) {
          statusText = 'reached_destination'.tr();
        } else {
          statusText = 'arrived_station'.tr(args: [currentStation.stationName]);
        }
      } else if (currentLoc.status == 'unknown') {
        if (currentStation.stationCode == startStation.stationCode) {
          if (currentIndex == 0) {
            statusText = 'not_started_from'.tr(args: [currentStation.stationName]);
          } else {
            statusText = 'arrived_station'.tr(args: [currentStation.stationName]);
          }
        } else if (currentStation.stationCode == destStation.stationCode) {
          statusText = 'reached_destination'.tr();
        } else {
          statusText = 'departed_from'.tr(args: [currentStation.stationName]);
        }
      } else {
        if (nextStation != null) {
          if (currentLoc.status == 'arrived' || currentLoc.status == 'at-station') {
            if (currentStation.stationCode == destStation.stationCode) {
              statusText = 'reached_destination'.tr();
            } else {
              statusText = 'arrived_station'.tr(args: [nextStation.stationName]);
            }
          } else {
            statusText =
                'departed_from'.tr(args: [currentStation.stationName]);
          }
        } else {
          statusText = 'passed_station'.tr(args: [currentStation.stationName]);
        }
      }

      int d = currentStation.delayDeparture ?? currentStation.delayArrival ?? 0;
      if (d > 0) {
        isLate = true;
        if (d >= 60) {
          final h = d ~/ 60;
          final m = d % 60;
          delayText = '${h}h ${m > 0 ? '${m}m ' : ''}LATE';
          delayColor = AppTheme.statusCancelled;
        } else if (d > 30) {
          delayText = '${d}M LATE';
          delayColor = Colors.orange;
        } else {
          delayText = '${d}M LATE';
          delayColor = AppTheme.statusConfirmed;
        }
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {

      if (_currentStatusText != statusText && mounted) {

        setState(() => _currentStatusText = statusText);

      }

    });

    

    final currentStation =
        currentIndex != -1 ? _currentData.route[currentIndex] : null;
    final nextStation =
        (currentIndex != -1 && currentIndex < _currentData.route.length - 1)
            ? _currentData.route[currentIndex + 1]
            : null;

    RouteStation? nextHaltStation;
    if (currentIndex != -1) {
      for (int i = currentIndex + 1; i < _currentData.route.length; i++) {
        if (_currentData.route[i].isHalt) {
          nextHaltStation = _currentData.route[i];
          break;
        }
      }
    }

    double exactCurrentDistance = 0.0;
    if (currentStation != null) {
      exactCurrentDistance = currentStation.distance.toDouble();
      if (nextStation != null && currentLoc.status == 'departed') {
        exactCurrentDistance += (nextStation.distance - currentStation.distance) *
            currentLoc.segmentProgress;
      }
    }

    return GestureDetector(
      onTap: () => setState(() => _isCardExpanded = !_isCardExpanded),
      child: Container(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 5,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statusText,
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (isLate)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: delayColor,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                delayText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (isLate) const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _formatLastUpdate(_currentData.lastUpdate),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (nextHaltStation != null) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                    child: Icon(
                      _isCardExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                      color: Colors.white54,
                      size: 20,
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'NEXT STOP',
                          style: TextStyle(
                            fontSize: 9,
                            letterSpacing: 0.5,
                            color: Colors.white.withOpacity(0.6),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          nextHaltStation.stationName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold, 
                            fontSize: 14, 
                            color: Colors.white
                          ),
                          textAlign: TextAlign.right,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${(nextHaltStation.distance - exactCurrentDistance).clamp(0.0, 9999.0).toStringAsFixed(1)} km   ${TimeFormatter.format12Hour(nextHaltStation.actualArrival?.isNotEmpty == true ? nextHaltStation.actualArrival! : nextHaltStation.scheduledArrival!)}',
                          style: const TextStyle(
                            fontSize: 11, 
                            color: Colors.white70, 
                            fontWeight: FontWeight.w500
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              child: _isCardExpanded
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 12),
                        const Divider(color: Colors.white24, height: 1, thickness: 1),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                                  children: [
                                    TextSpan(text: '${(destStation.distance - exactCurrentDistance).clamp(0.0, 9999.0).toStringAsFixed(0)} km left to reach '),
                                    TextSpan(
                                      text: destStation.stationName,
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            RichText(
                              text: TextSpan(
                                style: const TextStyle(fontSize: 11, color: Colors.white70),
                                children: [
                                  const TextSpan(text: 'ETA: '),
                                  TextSpan(
                                    text: TimeFormatter.format12Hour(destStation.actualArrival?.isNotEmpty == true ? destStation.actualArrival! : destStation.scheduledArrival!),
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }
}
