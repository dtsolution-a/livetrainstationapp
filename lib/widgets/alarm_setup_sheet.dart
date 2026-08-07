import 'package:flutter/material.dart';
import '../models/live_status.dart';
import '../services/alarm_service.dart';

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
  RouteStation? _selectedStation;
  double _selectedDistance = 10.0; // default 10 km

  final List<double> _distanceOptions = [30.0, 20.0, 10.0, 5.0, 2.0, 0.0];

  @override
  void initState() {
    super.initState();
    // Default to the last station if available
    if (widget.liveStatus.route.isNotEmpty) {
      _selectedStation = widget.liveStatus.route.last;
    }
  }

  void _saveAlarm() async {
    if (_selectedStation == null) return;
    
    // Call AlarmService
    final service = AlarmService();
    await service.startAlarm(
      widget.trainNumber, 
      widget.date, 
      _selectedStation!.stationCode, 
      _selectedDistance
    );
    
    if (mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Destination alarm set for ${_selectedStation!.stationName} at ${_selectedDistance > 0 ? '${_selectedDistance.toInt()} km before' : 'Arrival'}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Set Destination Alarm', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Select Destination Station', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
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
                hint: const Text('Select Station'),
                items: widget.liveStatus.route.where((s) => s.isHalt).map((station) {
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
          Text('Alert Me Before', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _distanceOptions.map((dist) {
              final isSelected = _selectedDistance == dist;
              final label = dist == 0.0 ? 'On Arrival' : '${dist.toInt()} km';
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
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _selectedStation == null ? null : _saveAlarm,
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Start Smart Alarm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
        ],
      ),
    );
  }
}
