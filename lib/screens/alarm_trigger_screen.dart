import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AlarmTriggerScreen extends StatefulWidget {
  final String stationName;
  final double distance;

  const AlarmTriggerScreen({super.key, required this.stationName, required this.distance});

  @override
  State<AlarmTriggerScreen> createState() => _AlarmTriggerScreenState();
}

class _AlarmTriggerScreenState extends State<AlarmTriggerScreen> with SingleTickerProviderStateMixin {
  final AudioPlayer _audioPlayer = AudioPlayer();
  late AnimationController _animationController;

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
    _audioPlayer.setReleaseMode(ReleaseMode.loop);
    // Ideally play a local asset, e.g. await _audioPlayer.play(AssetSource('audio/alarm.mp3'));
    // Since we don't have an asset, we rely on vibration.
    bool? hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator == true) {
      Vibration.vibrate(pattern: [500, 1000, 500, 1000], repeat: 1);
    }
  }

  void _stopAlarm() async {
    await _audioPlayer.stop();
    Vibration.cancel();
    
    // Clear alarm preferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('alarm_train_no');
    
    if (mounted) {
      Navigator.pop(context);
    }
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
              const SizedBox(height: 48),
              ElevatedButton.icon(
                onPressed: _stopAlarm,
                icon: const Icon(Icons.stop, color: Colors.red),
                label: const Text('DISMISS ALARM', style: TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
