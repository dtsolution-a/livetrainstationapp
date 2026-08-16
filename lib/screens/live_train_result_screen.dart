import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Refresh immediately and re-schedule polling when app comes to foreground.
      _handleRefresh(silent: false);
      _scheduleNextRefresh();
    } else if (state == AppLifecycleState.paused) {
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
      if (diff.inMinutes < 1) return 'just now';
      if (diff.inMinutes < 60) {
        return '${diff.inMinutes} minute${diff.inMinutes == 1 ? '' : 's'} ago';
      }
      if (diff.inHours < 24) {
        return '${diff.inHours} hour${diff.inHours == 1 ? '' : 's'} ago';
      }
      return '${dt.day}/${dt.month}/${dt.year}';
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
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: _buildInfoCard(context),
            ),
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
      bottomNavigationBar: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildBottomAlarmSection(context),
            const AdPlaceholder(
              type: AdType.banner,
              height: adBannerHeight,
            ),
          ],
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      color: theme.colorScheme.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${_currentData.trainNumber} · ${_currentData.trainName}',
                  style: TextStyle(
                    color: fgColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                children: [
                  GestureDetector(
                    onTap: () async {
                      try {
                        SimplePip().enterPipMode();
                      } catch (e) {
                        debugPrint('PIP error: $e');
                      }
                    },
                    child: Icon(Icons.picture_in_picture_alt, color: fgColor, size: 22),
                  ),
                  const SizedBox(width: 16),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(Icons.close, color: fgColor, size: 24),
                  ),
                ],
              ),
            ],
          ),
          if (_isGpsEstimate) ...[
            const SizedBox(height: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.gps_fixed_rounded, color: fgColor, size: 12),
                  const SizedBox(width: 4),
                  Text(
                    'Offline · GPS estimate',
                    style: TextStyle(
                      color: fgColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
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
        
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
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
              'Arrival',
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
              'Departure',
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
    final theme = Theme.of(context);
    final currentLoc = _currentData.currentLocation;
    int currentIndex = _currentData.route
        .indexWhere((s) => s.stationCode == currentLoc.stationCode);

    int dIndex = widget.destStationCode != null
        ? _currentData.route
            .indexWhere((s) => s.stationCode == widget.destStationCode)
        : -1;
    if (dIndex == -1) dIndex = _currentData.route.length - 1;
    final destStation = _currentData.route[dIndex];

    String statusText = 'Location unknown';
    String delayText = 'ON TIME';
    bool isLate = false;

    if (currentIndex != -1) {
      final currentStation = _currentData.route[currentIndex];

      if (currentIndex > dIndex ||
          (currentIndex == dIndex && currentLoc.status == 'departed')) {
        statusText = 'Crossed ${destStation.stationName}';
      } else if (currentLoc.status == 'arrived' || (currentIndex == 0 && currentLoc.segmentProgress == 0 && currentLoc.status != 'departed')) {
        if (currentIndex == 0 && (currentLoc.status != 'departed' || currentLoc.segmentProgress == 0)) {
          statusText = 'Not started from ${currentStation.stationName}';
        } else if (currentIndex == dIndex) {
          statusText = 'Reached at destination';
        } else {
          statusText = 'Arrived ${currentStation.stationName}';
        }
      } else {
        if (currentIndex < _currentData.route.length - 1) {
          if (currentIndex == 0 && currentLoc.segmentProgress == 0) {
            statusText = 'Not started from ${currentStation.stationName}';
          } else {
            final nextStation = _currentData.route[currentIndex + 1];
            final totalDist =
                nextStation.distance - currentStation.distance;
            final remainingDist =
                totalDist * (1.0 - currentLoc.segmentProgress);
            statusText =
                '${remainingDist.toStringAsFixed(1)} km to ${nextStation.stationName}';
          }
        } else {
          statusText = 'Passed ${currentStation.stationName}';
        }
      }

      if ((currentStation.delayDeparture ?? 0) > 0) {
        delayText = _formatDelay(currentStation.delayDeparture!);
        isLate = true;
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_currentStatusText != statusText && mounted) {
        setState(() => _currentStatusText = statusText);
      }
    });

    return GestureDetector(
      onTap: () => setState(() => _isCardExpanded = !_isCardExpanded),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isDark(context)
                  ? Colors.black.withValues(alpha: 0.5)
                  : Colors.black.withValues(alpha: 0.15),
              blurRadius: 16,
              offset: const Offset(0, 8),
              spreadRadius: 2,
            )
          ],
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        statusText,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (isLate)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.statusCancelled,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                delayText,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          if (isLate) const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Updated ${_formatLastUpdate(_currentData.lastUpdate)}',
                              style: TextStyle(
                                color: AppTheme.mutedColor(context),
                                fontSize: 12,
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
                const SizedBox(width: 16),
                FloatingActionButton(
                  heroTag: 'refresh_fab',
                  onPressed: () => _handleRefresh(silent: false),
                  mini: true,
                  elevation: 0,
                  backgroundColor: theme.colorScheme.primary,
                  child: Icon(
                    Icons.refresh,
                    color: isDark(context)
                        ? AppTheme.darkBackground
                        : Colors.white,
                  ),
                ),
              ],
            ),

            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              child: _isCardExpanded
                  ? Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: _buildInlineDetails(
                          context, delayText, isLate, currentIndex),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      ),
    );
  }

  bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  Widget _buildInlineDetails(
    BuildContext context,
    String delayText,
    bool isLate,
    int currentIndex,
  ) {
    final theme = Theme.of(context);
    final border = AppTheme.borderColor(context);
    final muted = AppTheme.mutedColor(context);
    final currentLoc = _currentData.currentLocation;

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
    final currentStation =
        currentIndex != -1 ? _currentData.route[currentIndex] : null;
    final nextStation =
        (currentIndex != -1 && currentIndex < _currentData.route.length - 1)
            ? _currentData.route[currentIndex + 1]
            : null;

    double progressPercent = 0.0;
    double exactCurrentDistance = 0.0;
    if (currentStation != null) {
      exactCurrentDistance = currentStation.distance.toDouble();
      if (nextStation != null && currentLoc.status == 'departed') {
        exactCurrentDistance += (nextStation.distance - currentStation.distance) *
            currentLoc.segmentProgress;
      }
      final totalDistance =
          destStation.distance - startStation.distance;
      if (totalDistance > 0) {
        progressPercent =
            (exactCurrentDistance - startStation.distance) / totalDistance;
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        const SizedBox(height: 8),

        // Progress Bar
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      startStation.stationName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 11),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      destStation.stationName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 11),
                      textAlign: TextAlign.right,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Stack(
                alignment: Alignment.centerLeft,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  FractionallySizedBox(
                    widthFactor: progressPercent.clamp(0.0, 1.0),
                    child: Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Positioned(
                    left: (MediaQuery.of(context).size.width - 88) *
                            progressPercent.clamp(0.0, 1.0) -
                        10,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.train_rounded,
                          color: Colors.white, size: 12),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Next stop + destination cards
        Row(
          children: [
            if (nextStation != null && currentIndex <= dIndex)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('NEXT STOP',
                          style: TextStyle(
                              fontSize: 9,
                              color: muted,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        nextStation.stationName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(nextStation.distance - exactCurrentDistance).clamp(0.0, 9999.0).toStringAsFixed(1)} km',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                      if ((nextStation.actualArrival?.isNotEmpty ?? false) || (nextStation.scheduledArrival?.isNotEmpty ?? false)) ...[
                        const SizedBox(height: 2),
                        Text(
                          'ETA: ${TimeFormatter.format12Hour(nextStation.actualArrival?.isNotEmpty == true ? nextStation.actualArrival! : nextStation.scheduledArrival!)}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
            if (nextStation != null && currentIndex <= dIndex)
              const SizedBox(width: 12),
            if (currentIndex <= dIndex)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('TO REACH',
                          style: TextStyle(
                              fontSize: 9,
                              color: muted,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(
                        destStation.stationName,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${(destStation.distance - exactCurrentDistance).clamp(0.0, 9999.0).toStringAsFixed(1)} km',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                      if ((destStation.actualArrival?.isNotEmpty ?? false) || (destStation.scheduledArrival?.isNotEmpty ?? false)) ...[
                        const SizedBox(height: 2),
                        Text(
                          'ETA: ${TimeFormatter.format12Hour(destStation.actualArrival?.isNotEmpty == true ? destStation.actualArrival! : destStation.scheduledArrival!)}',
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                        ),
                      ]
                    ],
                  ),
                ),
              ),
          ],
        ),

        if (isLate) const SizedBox(height: 12),
        if (isLate)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.statusCancelled.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppTheme.statusCancelled.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: AppTheme.statusCancelled, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Delayed by $delayText at ${currentStation?.stationName ?? 'current location'}',
                    style: const TextStyle(
                      color: AppTheme.statusCancelled,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
