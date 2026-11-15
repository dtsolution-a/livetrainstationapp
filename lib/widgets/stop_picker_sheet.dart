import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/reservation.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';

/// Bottom sheet listing a train's stops (in route order) with a search box.
/// Returns the chosen stop, or null if dismissed.
Future<TrainStop?> showStopPicker(
  BuildContext context, {
  required String title,
  required List<TrainStop> stops,
  String? selectedCode,
}) {
  return showModalBottomSheet<TrainStop>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _StopPicker(title: title, stops: stops, selectedCode: selectedCode),
  );
}

class _StopPicker extends StatefulWidget {
  final String title;
  final List<TrainStop> stops;
  final String? selectedCode;
  const _StopPicker({required this.title, required this.stops, this.selectedCode});

  @override
  State<_StopPicker> createState() => _StopPickerState();
}

class _StopPickerState extends State<_StopPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lang = context.locale.languageCode;
    final lookup = StationLookupService.instance;
    final q = _q.trim().toLowerCase();
    final shown = widget.stops.where((s) {
      if (q.isEmpty) return true;
      return s.code.toLowerCase().contains(q) ||
          s.name.toLowerCase().contains(q) ||
          lookup.stationName(s.code, s.name, lang).toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(widget.title, style: theme.textTheme.titleLarge),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: TextField(
                  onChanged: (v) => setState(() => _q = v),
                  decoration: InputDecoration(
                    hintText: 'sf_search_station_hint'.tr(),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.builder(
                  itemCount: shown.length,
                  itemBuilder: (_, i) {
                    final s = shown[i];
                    final selected = s.code == widget.selectedCode;
                    final time = s.departure ?? s.arrival;
                    return ListTile(
                      selected: selected,
                      leading: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(s.code, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary)),
                      ),
                      title: Text(lookup.stationName(s.code, s.name, lang)),
                      trailing: time == null
                          ? null
                          : Text(time, style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedColor(context))),
                      onTap: () => Navigator.of(context).pop(s),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
