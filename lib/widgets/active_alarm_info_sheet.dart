import 'package:easy_localization/easy_localization.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class ActiveAlarmInfoSheet extends StatefulWidget {
  final String destName;
  final double remainingKm;
  final double triggerDistance;
  final VoidCallback onCancel;

  const ActiveAlarmInfoSheet({
    super.key,
    required this.destName,
    required this.remainingKm,
    required this.triggerDistance,
    required this.onCancel,
  });

  @override
  State<ActiveAlarmInfoSheet> createState() => _ActiveAlarmInfoSheetState();
}

class _ActiveAlarmInfoSheetState extends State<ActiveAlarmInfoSheet> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Auto-dismiss after 4 seconds
    _timer = Timer(const Duration(seconds: 4), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final distanceToTrigger = (widget.remainingKm - widget.triggerDistance).clamp(0.0, double.infinity);
    final String distanceStr = distanceToTrigger == 0.0 ? 'triggering_soon'.tr() : 'km_left'.tr(args: [distanceToTrigger.toStringAsFixed(1)]);

    return Container(
      margin: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(context).padding.bottom),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 16,
            spreadRadius: 4,
          )
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            const Icon(Icons.alarm_on_rounded, color: Colors.amber, size: 48),
            const SizedBox(height: 12),
            Text(
              'alarm_active'.tr(),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'set_for'.tr(args: [widget.destName]),
              style: TextStyle(fontSize: 14, color: AppTheme.mutedColor(context)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: distanceToTrigger < 5.0 ? AppTheme.statusCancelled.withValues(alpha: 0.1) : Theme.of(context).colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.directions_transit_rounded,
                    color: distanceToTrigger < 5.0 ? AppTheme.statusCancelled : Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    distanceStr,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: distanceToTrigger < 5.0 ? AppTheme.statusCancelled : Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  _timer?.cancel();
                  widget.onCancel();
                },
                icon: const Icon(Icons.close_rounded),
                label: Text('cancel_alarm'.tr(), style: TextStyle(fontWeight: FontWeight.bold)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.statusCancelled,
                  side: const BorderSide(color: AppTheme.statusCancelled),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
