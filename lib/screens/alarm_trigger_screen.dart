import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import '../services/alarm_service.dart';
import '../services/route_cache_service.dart';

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
  final AudioPlayer _audioPlayer = AudioPlayer();
  late AnimationController _animationController;
  bool _busy = false;

  bool get _canSnooze => widget.trainNo != null && widget.destCode != null;

  @override
  void initState() {
    super.initState();
    _playAlarm();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  void _playAlarm() async {
    await _audioPlayer.setReleaseMode(ReleaseMode.loop);
    try {
      await _audioPlayer.play(AssetSource('audio/alarm.wav'));
    } catch (_) {
      // Audio device unavailable (silent/DND edge cases) — vibration below
      // still carries the alert.
    }
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      Vibration.vibrate(pattern: [500, 1000, 500, 1000], repeat: 1);
    }
  }

  Future<void> _stopEffects() async {
    await _audioPlayer.stop();
    Vibration.cancel();
  }

  Future<void> _dismiss() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _stopEffects();
    // Single writer: AlarmService owns every alarm-related prefs key, so
    // dismiss always leaves a fully clean state, never a partial one.
    await AlarmService().stopAlarm();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _snooze() async {
    if (_busy || !_canSnooze) return;
    setState(() => _busy = true);
    await _stopEffects();

    // Re-arm with a tighter buffer so it fires again soon rather than not
    // at all; carry forward whatever route we still have cached so GPS
    // fallback keeps working through the snooze window too.
    final cachedRoute = RouteCacheService().get(widget.trainNo!, widget.date ?? '');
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
    _audioPlayer.dispose();
    Vibration.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.red.shade900,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1.1).animate(_animationController),
                child: const Icon(Icons.warning_rounded, color: Colors.white, size: 100),
              ),
              const SizedBox(height: 24),
              const Text(
                'DESTINATION AHEAD!',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                widget.stationName,
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Only ${widget.distance.toStringAsFixed(1)} km remaining',
                style: TextStyle(fontSize: 20, color: Colors.white.withValues(alpha: 0.9)),
                textAlign: TextAlign.center,
              ),
              if (widget.isGpsEstimate) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Based on GPS estimate (offline)',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
              const SizedBox(height: 48),
              ElevatedButton.icon(
                onPressed: _busy ? null : _dismiss,
                icon: const Icon(Icons.stop, color: Colors.red),
                label: const Text('DISMISS ALARM', style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
              ),
              if (_canSnooze) ...[
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: _busy ? null : _snooze,
                  icon: const Icon(Icons.snooze_rounded, color: Colors.white),
                  label: const Text('Snooze 2 km', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
