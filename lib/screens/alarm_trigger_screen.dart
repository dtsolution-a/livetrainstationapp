import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../services/alarm_service.dart';
import '../services/route_cache_service.dart';
import 'package:provider/provider.dart';
import '../providers/alarm_provider.dart';

class AlarmTriggerScreen extends StatefulWidget {
  final String stationName;
  final double distance;
  final bool isGpsEstimate;

  /// Present only when the alarm carried its full context through the
  /// notification payload (current app version always does). Needed to
  /// re-arm on Snooze; if absent (e.g. a stale notification from before an
  /// app update), Snooze is simply hidden rather than guessing.
  final String? trainNo;
  final String? date;
  final String? destCode;

  const AlarmTriggerScreen({
    super.key,
    required this.stationName,
    required this.distance,
    this.isGpsEstimate = false,
    this.trainNo,
    this.date,
    this.destCode,
  });

  @override
  State<AlarmTriggerScreen> createState() => _AlarmTriggerScreenState();
}

class _AlarmTriggerScreenState extends State<AlarmTriggerScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  bool _busy = false;

  bool get _canSnooze => widget.trainNo != null && widget.destCode != null;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  Future<void> _stopEffects() async {
    // The background service handles stopping the audio when 'stopService' is invoked.
  }

  Future<void> _dismiss() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _stopEffects();
    if (mounted) {
      await context.read<AlarmProvider>().cancel();
      Navigator.pop(context);
    }
  }

  Future<void> _snooze() async {
    if (_busy || !_canSnooze) return;
    setState(() => _busy = true);
    await _stopEffects();

    // Re-arm with a tighter buffer so it fires again soon rather than not
    // at all; carry forward whatever route we still have cached so GPS
    // fallback keeps working through the snooze window too.
    final cachedRoute = RouteCacheService().get(widget.trainNo!, widget.date ?? '', lang: context.locale.languageCode);
    await AlarmService().startAlarm(
      widget.trainNo!,
      widget.date ?? '',
      widget.destCode!,
      2.0,
      destStationName: widget.stationName,
      routeSnapshot: cachedRoute,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black54, // Semi-transparent overlay
      body: SafeArea(
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 16,
                  spreadRadius: 4,
                )
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.1).animate(_animationController),
                  child: Icon(Icons.notifications_active_rounded, color: Theme.of(context).colorScheme.primary, size: 80),
                ),
                const SizedBox(height: 24),
                Text(
                  'dest_ahead'.tr(),
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  widget.stationName,
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'only_km_remaining'.tr(args: [widget.distance.toStringAsFixed(1)]),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
                if (widget.isGpsEstimate) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'gps_estimate_offline'.tr(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _dismiss,
                    icon: const Icon(Icons.stop_circle_rounded),
                    label: Text('dismiss'.tr(), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
                if (_canSnooze) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _busy ? null : _snooze,
                    icon: const Icon(Icons.snooze_rounded),
                    label: Text('snooze_2km'.tr(), style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
