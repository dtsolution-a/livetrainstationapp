import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/search_result.dart';
import '../utils/time_formatter.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';
import '../providers/live_tracking_provider.dart';
import 'live_screen.dart';
import 'train_info_result_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  final String from;
  final String to;
  final List<TrainSearchResult> trains;

  const SearchResultsScreen({super.key, required this.from, required this.to, required this.trains});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  DateTime? _selectedDate;

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Future<void> _viewRoute(BuildContext context, String trainNo) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    try {
      final provider = context.read<LiveTrackingProvider>();
      final info = await provider.getTrainInfo(trainNo);
      if (context.mounted) {
        Navigator.pop(context); // close dialog
        if (info != null) {
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => TrainInfoResultScreen(data: info)));
        } else {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Route details not available')));
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // close dialog
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Failed to load route')));
      }
    }
  }

  Widget _buildRunningDays(BuildContext context, String runningDays) {
    final theme = Theme.of(context);
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S']; // Assuming index 0 = Monday based on IRCTC standard
    
    if (runningDays == '1111111') {
      return Text('Runs Daily', style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.deepTeal, fontWeight: FontWeight.bold));
    }
    if (runningDays.length != 7) {
      return const SizedBox();
    }
    
    return Row(
      children: List.generate(7, (i) {
        final isActive = runningDays[i] == '1';
        return Padding(
          padding: const EdgeInsets.only(right: 6.0),
          child: Text(
            days[i],
            style: theme.textTheme.labelMedium?.copyWith(
              color: isActive ? AppTheme.deepTeal : AppTheme.mutedColor(context),
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final filteredTrains = _selectedDate == null 
        ? widget.trains 
        : widget.trains.where((t) {
            if (t.runningDays == '1111111') return true;
            if (t.runningDays.length != 7) return false;
            final index = _selectedDate!.weekday - 1; // Monday = 1 in Dart, index is 0
            return t.runningDays[index] == '1';
          }).toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.from} → ${widget.to}', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
            Text('${filteredTrains.length} train${filteredTrains.length == 1 ? '' : 's'} found', style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor(context), fontSize: 13)),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ]
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All Dates'),
                  selected: _selectedDate == null,
                  onSelected: (v) => setState(() => _selectedDate = null),
                  selectedColor: theme.colorScheme.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _selectedDate == null ? (isDark ? AppTheme.darkBackground : Colors.white) : theme.colorScheme.onSurface, fontWeight: _selectedDate == null ? FontWeight.bold : FontWeight.normal),
                ),
                ChoiceChip(
                  label: const Text('Today'),
                  selected: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now()),
                  onSelected: (v) => setState(() => _selectedDate = DateTime.now()),
                  selectedColor: theme.colorScheme.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now()) ? (isDark ? AppTheme.darkBackground : Colors.white) : theme.colorScheme.onSurface, fontWeight: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now()) ? FontWeight.bold : FontWeight.normal),
                ),
                ChoiceChip(
                  label: const Text('Tomorrow'),
                  selected: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now().add(const Duration(days: 1))),
                  onSelected: (v) => setState(() => _selectedDate = DateTime.now().add(const Duration(days: 1))),
                  selectedColor: theme.colorScheme.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now().add(const Duration(days: 1))) ? (isDark ? AppTheme.darkBackground : Colors.white) : theme.colorScheme.onSurface, fontWeight: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now().add(const Duration(days: 1))) ? FontWeight.bold : FontWeight.normal),
                ),
                ActionChip(
                  avatar: Icon(Icons.calendar_today, size: 16, color: theme.colorScheme.primary),
                  label: Text(
                    _selectedDate != null && !_isSameDay(_selectedDate!, DateTime.now()) && !_isSameDay(_selectedDate!, DateTime.now().add(const Duration(days: 1))) 
                        ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}' 
                        : 'Calendar',
                    style: TextStyle(fontWeight: FontWeight.w500, color: theme.colorScheme.onSurface),
                  ),
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate ?? DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 30)),
                      lastDate: DateTime.now().add(const Duration(days: 120)),
                    );
                    if (date != null) {
                      setState(() => _selectedDate = date);
                    }
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: filteredTrains.isEmpty
              ? _emptyState(context)
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredTrains.length,
                  itemBuilder: (context, i) {
                    final t = filteredTrains[i];
                    final checkDate = _selectedDate ?? DateTime.now();
                    final checkIndex = checkDate.weekday - 1; // 0 = Mon
                    final runsOnSelectedDate = t.runningDays.length == 7 && t.runningDays[checkIndex] == '1';

                    final bool stationMismatch = t.fromStationCode != widget.from || t.toStationCode != widget.to;

                    return PremiumCard(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (stationMismatch)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.tertiary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.colorScheme.tertiary.withValues(alpha: 0.3)),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.info_outline, size: 16, color: theme.colorScheme.tertiary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Note: This train runs from ${t.fromStationCode} to ${t.toStationCode}',
                                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.tertiary, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.tertiary.withValues(alpha: 0.2),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.train_rounded, color: theme.colorScheme.primary, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${t.trainNumber} - ${t.trainName}',
                                      style: theme.textTheme.titleMedium,
                                    ),
                                    if (!runsOnSelectedDate) ...[
                                      const SizedBox(height: 2),
                                      Text('Not running on selected date', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.statusCancelled)),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(TimeFormatter.format12Hour(t.fromTime), style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary)),
                                  const SizedBox(height: 4),
                                  Text(t.fromStationCode, style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.mutedColor(context))),
                                ],
                              ),
                              Column(
                                children: [
                                  Icon(Icons.arrow_forward_rounded, size: 16, color: AppTheme.mutedColor(context)),
                                  const SizedBox(height: 4),
                                  Text(t.travelTime, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(TimeFormatter.format12Hour(t.toTime), style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary)),
                                  const SizedBox(height: 4),
                                  Text(t.toStationCode, style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.mutedColor(context))),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildRunningDays(context, t.runningDays),
                              if (t.distance.isNotEmpty)
                                Text('${t.distance} km', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedColor(context))),
                            ],
                          ),
                          
                          // Buttons for Route and Live
                          const SizedBox(height: 16),
                          Divider(color: theme.dividerColor.withValues(alpha: 0.5)),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => _viewRoute(context, t.trainNumber),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: theme.colorScheme.primary,
                                    side: BorderSide(color: theme.colorScheme.primary),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                  child: const Text('View Route', style: TextStyle(fontWeight: FontWeight.bold)),
                                ),
                              ),
                              if (runsOnSelectedDate) ...[
                                const SizedBox(width: 12),
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () {
                                      Navigator.of(context).push(MaterialPageRoute(
                                        builder: (_) => LiveScreen(
                                          initialMode: 'train', 
                                          initialQuery: t.trainNumber,
                                          boardStationCode: t.fromStationCode,
                                          destStationCode: t.toStationCode,
                                        ),
                                      ));
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: theme.colorScheme.primary,
                                      foregroundColor: isDark ? AppTheme.darkBackground : Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      padding: const EdgeInsets.symmetric(vertical: 12),
                                      elevation: 0,
                                    ),
                                    child: const Text('View Live', style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              ]
                            ],
                          )

                        ],
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.dividerColor.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.search_off_rounded, size: 64, color: muted),
          ),
          const SizedBox(height: 24),
          Text('No trains found', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            _selectedDate == null ? 'Try searching for different stations.' : 'No trains running on selected date.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
