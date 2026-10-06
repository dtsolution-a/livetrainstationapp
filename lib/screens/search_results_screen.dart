import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/search_result.dart';
import '../utils/time_formatter.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';
import '../providers/live_tracking_provider.dart';
import '../providers/search_provider.dart';
import '../providers/search_provider.dart';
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
  DateTime? _selectedDate = DateTime.now();
  final GlobalKey _upcomingTrainKey = GlobalKey();
  int _firstUpcomingIndex = -1;

  @override
  void initState() {
    super.initState();
    _scrollToUpcomingTrain();
  }

  void _scrollToUpcomingTrain() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      if (_upcomingTrainKey.currentContext != null) {
        Scrollable.ensureVisible(
          _upcomingTrainKey.currentContext!,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
          alignment: 0.05, // Show a bit of space above it
        );
      }
    });
  }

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
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('route_not_available'.tr())));
        }
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // close dialog
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('failed_to_load_route'.tr())));
      }
    }
  }

  Widget _buildRunningDays(BuildContext context, String runningDays) {
    final theme = Theme.of(context);
    final days = ['M', 'T', 'W', 'T', 'F', 'S', 'S']; // Assuming index 0 = Monday based on IRCTC standard
    
    if (runningDays == '1111111') {
      return Text('runs_daily'.tr(), style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.deepTeal, fontWeight: FontWeight.bold));
    }
    if (RegExp(r'[A-Za-z]').hasMatch(runningDays)) {
      
      String displayDays = runningDays;
      if (context.locale.languageCode == 'hi') {
        final Map<String, String> dayMap = {
          'MON': 'mon_short'.tr(),
          'TUE': 'tue_short'.tr(),
          'WED': 'wed_short'.tr(),
          'THU': 'thu_short'.tr(),
          'FRI': 'fri_short'.tr(),
          'SAT': 'sat_short'.tr(),
          'SUN': 'sun_short'.tr(),
        };
        dayMap.forEach((enDay, hiDay) {
          displayDays = displayDays.replaceAll(enDay, hiDay);
        });
      }
      return Text(displayDays, style: theme.textTheme.labelMedium?.copyWith(color: AppTheme.deepTeal, fontWeight: FontWeight.bold));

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
            if (RegExp(r'[A-Za-z]').hasMatch(t.runningDays)) {
              final days = const ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
              final index = _selectedDate!.weekday - 1;
              return t.runningDays.contains(days[index]);
            }
            if (t.runningDays.length != 7) return false;
            final index = _selectedDate!.weekday - 1; // Monday = 1 in Dart, index is 0
            return t.runningDays[index] == '1';
          }).toList();

    _firstUpcomingIndex = -1;
    if (_selectedDate != null && _isSameDay(_selectedDate!, DateTime.now())) {
      final now = DateTime.now();
      final currentMins = now.hour * 60 + now.minute;
      for (int i = 0; i < filteredTrains.length; i++) {
        final t = filteredTrains[i];
        if (t.fromTime.contains(':')) {
          final parts = t.fromTime.split(':');
          final trainMins = (int.tryParse(parts[0].trim()) ?? 0) * 60 + (int.tryParse(parts[1].trim()) ?? 0);
          if (trainMins >= currentMins) {
            _firstUpcomingIndex = i;
            break;
          }
        }
      }
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${widget.from} → ${widget.to}', style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
            Text('${filteredTrains.length} ' + 'trains_found'.tr(), style: theme.textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor(context), fontSize: 13)),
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
                  label: Text('today'.tr()),
                  selected: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now()),
                  onSelected: (v) {
                    setState(() => _selectedDate = DateTime.now());
                    _scrollToUpcomingTrain();
                  },
                  selectedColor: theme.colorScheme.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now()) ? (isDark ? AppTheme.darkBackground : Colors.white) : theme.colorScheme.onSurface, fontWeight: _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now()) ? FontWeight.bold : FontWeight.normal),
                ),
                ChoiceChip(
                  label: Text('tomorrow'.tr()),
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
                        : 'calendar'.tr(),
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
                ChoiceChip(
                  label: Text('all_dates'.tr()),
                  selected: _selectedDate == null,
                  onSelected: (v) => setState(() => _selectedDate = null),
                  selectedColor: theme.colorScheme.primary,
                  showCheckmark: false,
                  labelStyle: TextStyle(color: _selectedDate == null ? (isDark ? AppTheme.darkBackground : Colors.white) : theme.colorScheme.onSurface, fontWeight: _selectedDate == null ? FontWeight.bold : FontWeight.normal),
                ),
              ],
            ),
          ),
          Expanded(
            child: filteredTrains.isEmpty
              ? _emptyState(context)
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: List.generate(filteredTrains.length, (i) {
                      final t = filteredTrains[i];
                      final checkDate = _selectedDate ?? DateTime.now();
                      final checkIndex = checkDate.weekday - 1; // 0 = Mon
                      
                      bool runsOnSelectedDate = false;
                      if (t.runningDays == '1111111') {
                        runsOnSelectedDate = true;
                      } else if (RegExp(r'[A-Za-z]').hasMatch(t.runningDays)) {
                        final days = const ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];
                        runsOnSelectedDate = t.runningDays.contains(days[checkIndex]);
                      } else if (t.runningDays.length == 7) {
                        runsOnSelectedDate = t.runningDays[checkIndex] == '1';
                      }

                      bool hasDeparted = false;
                      if (runsOnSelectedDate && _selectedDate != null && _isSameDay(_selectedDate!, DateTime.now())) {
                        final now = DateTime.now();
                        final currentMins = now.hour * 60 + now.minute;
                        if (t.fromTime.contains(':')) {
                          final parts = t.fromTime.split(':');
                          final trainMins = (int.tryParse(parts[0].trim()) ?? 0) * 60 + (int.tryParse(parts[1].trim()) ?? 0);
                          final actualMins = trainMins + t.liveDelayMinutes;
                          if (actualMins < currentMins) {
                            hasDeparted = true;
                          }
                        }
                      }

                      final bool stationMismatch = t.fromStationCode != widget.from || t.toStationCode != widget.to;

                      return PremiumCard(
                        key: i == _firstUpcomingIndex ? _upcomingTrainKey : null,
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(16),
                        onTap: () {
                          if (runsOnSelectedDate) {
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => LiveScreen(
                                initialMode: 'train', 
                                initialQuery: t.trainNumber,
                                boardStationCode: t.fromStationCode,
                                destStationCode: t.toStationCode,
                              ),
                            ));
                          } else {
                            _viewRoute(context, t.trainNumber);
                          }
                        },
                        child: Opacity(
                          opacity: hasDeparted ? 0.55 : 1.0,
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
                                        'note_train_runs'.tr(args: [t.fromStationCode, t.toStationCode]),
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
                                        Text('not_running_on_date'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.statusCancelled)),
                                      ],
                                      if (hasDeparted) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.error.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.3)),
                                          ),
                                          child: Text('departed'.tr(), style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.error, fontWeight: FontWeight.bold, fontSize: 10)),
                                        ),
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
                                Text('distance_km'.tr(args: [t.distance]), style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedColor(context))),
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
                                  child: Text('view_route'.tr(), style: TextStyle(fontWeight: FontWeight.bold)),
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
                                    child: Text('view_live'.tr(), style: TextStyle(fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              ]
                            ],
                          )

                        ],
                      ),
                      ),
                    );
                  }),
                ),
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
          Text('no_trains_found'.tr(), style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            _selectedDate == null ? 'try_other_stations'.tr() : 'no_trains_on_date'.tr(),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}
