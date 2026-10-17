import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../models/live_status.dart';
import '../providers/alarm_provider.dart';
import '../services/alarm_service.dart';
import '../services/gps_tracking_service.dart';
import 'location_disclosure_dialog.dart';

class AlarmSetupSheet extends StatefulWidget {
  final LiveStatus liveStatus;
  final String trainNumber;
  final String date;

  const AlarmSetupSheet({
    super.key,
    required this.liveStatus,
    required this.trainNumber,
    required this.date,
  });

  @override
  State<AlarmSetupSheet> createState() => _AlarmSetupSheetState();
}

class _AlarmSetupSheetState extends State<AlarmSetupSheet> {
  final _gpsTrackingService = GpsTrackingService();

  RouteStation? _selectedStation;
  double _selectedDistance = 10.0; // default 10 km
  bool _useMinutes = false;
  int _selectedMinutes = 15;

  static const _distanceOptions = [30.0, 20.0, 10.0, 5.0, 2.0];
  static const _minuteOptions = [30, 20, 15, 10, 5];

  bool? _locationGranted; // null = still checking
  bool _batteryPromptDismissed = false;
  bool _batteryOptimizationIgnored = false;
  bool _saving = false;
  bool _armed = false; // switches the sheet to the confirmation view

  @override
  void initState() {
    super.initState();
    if (widget.liveStatus.route.isNotEmpty) {
      _selectedStation = widget.liveStatus.route[widget.liveStatus.lastRunIndex];
    }
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    final locationGranted = await _gpsTrackingService.hasLocationPermission();
    bool batteryIgnored = false;
    try {
      batteryIgnored = await Permission.ignoreBatteryOptimizations.isGranted;
    } catch (_) {
      // Not available on this platform (e.g. iOS) — nothing to prompt for.
      batteryIgnored = true;
    }
    if (mounted) {
      setState(() {
        _locationGranted = locationGranted;
        _batteryOptimizationIgnored = batteryIgnored;
      });
    }
  }

  Future<void> _requestLocation() async {
    final granted = await LocationDisclosureDialog.requestWithDisclosure(context);
    if (mounted) setState(() => _locationGranted = granted);
  }

  Future<void> _requestBatteryExemption() async {
    try {
      final result = await Permission.ignoreBatteryOptimizations.request();
      if (mounted) setState(() => _batteryOptimizationIgnored = result.isGranted);
    } catch (_) {
      // Ignore — this is a best-effort reliability nudge, not a hard gate.
    }
    try {
      if (!await Permission.notification.isGranted) {
        await Permission.notification.request();
      }
    } catch (_) {}
  }

  /// Average km/min for the whole journey, derived from the cached
  /// schedule (first stop's departure to last stop's arrival). Used only
  /// to translate a "minutes before" choice into the km-based trigger the
  /// alarm actually runs on. Returns null if the schedule doesn't parse
  /// cleanly — the minutes option is hidden rather than shown with a
  /// silently wrong conversion.
  double? get _avgKmPerMinute {
    final route = widget.liveStatus.route;
    if (route.length < 2) return null;
    final startStr = route.first.scheduledDeparture ?? route.first.scheduledArrival;
    final last = route[widget.liveStatus.lastRunIndex];
    final first = route[widget.liveStatus.firstRunIndex];
    final endStr = last.scheduledArrival ?? last.scheduledDeparture;
    if (startStr == null || startStr.isEmpty || endStr == null || endStr.isEmpty) return null;
    try {
      final start = DateTime.parse(startStr);
      final end = DateTime.parse(endStr);
      final minutes = end.difference(start).inMinutes;
      final km = last.distance - first.distance;
      if (minutes <= 0 || km <= 0) return null;
      return km / minutes;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveAlarm() async {
    if (_selectedStation == null || _saving) return;

    try {
      if (!await Permission.notification.isGranted) {
        await Permission.notification.request();
      }
    } catch (_) {}

    if (!mounted) return;
    final alarmProvider = context.read<AlarmProvider>();
    if (alarmProvider.isActive && alarmProvider.trainNo != widget.trainNumber) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('replace_alarm_title'.tr()),
          content: Text('replace_alarm_body'.tr(args: ['${alarmProvider.trainNo}'])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('cancel'.tr())),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text('replace'.tr())),
          ],
        ),
      );
      if (replace != true) return;
    }

    setState(() => _saving = true);

    final service = AlarmService();
    await service.startAlarm(
      widget.trainNumber,
      widget.date,
      _selectedStation!.stationCode,
      _selectedDistance,
      destStationName: _selectedStation!.stationName,
      routeSnapshot: widget.liveStatus,
    );
    if (mounted) {
      await context.read<AlarmProvider>().refresh();
      setState(() {
        _saving = false;
        _armed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 48 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: _armed ? _buildArmedView(theme) : _buildSetupView(theme),
    );
  }

  Widget _buildArmedView(ThemeData theme) {
        return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: theme.colorScheme.primary, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 32),
        ),
        const SizedBox(height: 16),
        Text('alarm_armed'.tr(), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(
          'alarm_alert_before'.tr(namedArgs: {
            'km': _selectedDistance.toStringAsFixed(1),
            'station': _selectedStation?.stationName ?? '',
          }),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _armed = false),
                child: Text('edit'.tr()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary),
                child: Text('done'.tr(), style: const TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSetupView(ThemeData theme) {
    final avgKmPerMinute = _avgKmPerMinute;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('set_dest_alarm'.tr(), style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ],
        ),

        if (_locationGranted == false) ...[
          const SizedBox(height: 12),
          _PermissionCard(
            icon: Icons.location_on_rounded,
            text: 'perm_location_msg'.tr(),
            actionLabel: 'grant_access'.tr(),
            onAction: _requestLocation,
          ),
        ],
        if (_locationGranted == true && !_batteryOptimizationIgnored && !_batteryPromptDismissed) ...[
          const SizedBox(height: 12),
          _PermissionCard(
            icon: Icons.battery_charging_full_rounded,
            text: 'perm_battery_msg'.tr(),
            actionLabel: 'enable'.tr(),
            onAction: _requestBatteryExemption,
            onDismiss: () => setState(() => _batteryPromptDismissed = true),
          ),
        ],

        const SizedBox(height: 16),
        Text('select_dest_station'.tr(), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: theme.dividerColor),
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<RouteStation>(
              isExpanded: true,
              value: _selectedStation,
              hint: Text('select_station'.tr()),
              items: widget.liveStatus.route.where((s) => s.isHalt && !s.isCancelled && s.sequence >= widget.liveStatus.currentLocation.sequence).map((station) {
                return DropdownMenuItem<RouteStation>(
                  value: station,
                  child: Text('${station.stationName} (${station.stationCode})'),
                );
              }).toList(),
              onChanged: (val) => setState(() => _selectedStation = val),
            ),
          ),
        ),

        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('alert_me_before'.tr(), style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            if (avgKmPerMinute != null)
              ToggleButtons(
                borderRadius: BorderRadius.circular(8),
                constraints: const BoxConstraints(minHeight: 32, minWidth: 56),
                isSelected: [!_useMinutes, _useMinutes],
                onPressed: (index) => setState(() {
                  _useMinutes = index == 1;
                  _selectedDistance = _useMinutes ? _selectedMinutes * avgKmPerMinute : _selectedDistance;
                }),
                children: [Text('km'.tr()), Text('unit_min'.tr())],
              ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _useMinutes && avgKmPerMinute != null
              ? _minuteOptions.map((mins) {
                  final isSelected = _selectedMinutes == mins;
                  return ChoiceChip(
                    label: Text('mins_n'.tr(args: ['$mins'])),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _selectedMinutes = mins;
                          _selectedDistance = mins * avgKmPerMinute;
                        });
                      }
                    },
                    selectedColor: theme.colorScheme.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList()
              : _distanceOptions.map((dist) {
                  final isSelected = !_useMinutes && _selectedDistance == dist;
                  final label = 'distance_km'.tr(args: ['${dist.toInt()}']);
                  return ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) setState(() => _selectedDistance = dist);
                    },
                    selectedColor: theme.colorScheme.primary,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  );
                }).toList(),
        ),
        if (_useMinutes && avgKmPerMinute != null) ...[
          const SizedBox(height: 8),
          Text(
            'approx_km_before'.tr(args: [_selectedDistance.toStringAsFixed(1)]),
            style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color),
          ),
        ],

        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: (_selectedStation == null || _locationGranted != true || _saving) ? null : _saveAlarm,
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _saving
                ? const SizedBox(
                    height: 20, width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text('start_smart_alarm'.tr(), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}

class _PermissionCard extends StatelessWidget {
  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback? onDismiss;

  const _PermissionCard({
    required this.icon,
    required this.text,
    required this.actionLabel,
    required this.onAction,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: theme.textTheme.bodySmall),
                const SizedBox(height: 8),
                Row(
                  children: [
                    TextButton(
                      style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                      onPressed: onAction,
                      child: Text(actionLabel, style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
                    ),
                    if (onDismiss != null) ...[
                      const SizedBox(width: 12),
                      TextButton(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                        onPressed: onDismiss,
                        child: Text('not_now'.tr()),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
