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

  /// Journey date to show first (e.g. from a spoken request). Defaults to today.
  final DateTime? initialDate;

  const SearchResultsScreen({super.key, required this.from, required this.to, required this.trains, this.initialDate});

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late DateTime? _selectedDate = widget.initialDate ?? DateTime.now();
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
      if (context.locale.languageCode != 'en') {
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
          padding: const EdgeInsets.only(right: 4.0),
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

  void _openLive(BuildContext context, TrainSearchResult t) {
    // The live API is keyed by the train's origin date; when the passenger
    // boards N days after origin, step the chosen date back by N.
    DateTime? originDate;
    if (t.originDayShift > 0) {
      final d = _selectedDate ?? DateTime.now();
      originDate = DateTime(d.year, d.month, d.day).subtract(Duration(days: t.originDayShift));
    }
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => LiveScreen(
        initialMode: 'train',
        initialQuery: t.trainNumber,
        boardStationCode: t.fromStationCode,
        destStationCode: t.toStationCode,
        initialDate: originDate,
      ),
    ));
  }

  Widget _buildTrainCard(BuildContext context, TrainSearchResult t, int index, bool runs, bool hasDeparted, bool stationMismatch) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);

    Widget timeBlock(String time, String code, {String? suffix, CrossAxisAlignment align = CrossAxisAlignment.start}) {
      return Column(
        crossAxisAlignment: align,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(TimeFormatter.format12Hour(time), style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
              if (suffix != null) Text(' $suffix', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: theme.colorScheme.tertiary)),
            ],
          ),
          Text(code, style: TextStyle(fontSize: 11, color: muted)),
        ],
      );
    }

    Widget badge(String text, Color color) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Text(text, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color)),
        );

    return PremiumCard(
      key: index == _firstUpcomingIndex ? _upcomingTrainKey : null,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      onTap: () => runs ? _openLive(context, t) : _viewRoute(context, t.trainNumber),
      child: Opacity(
        opacity: hasDeparted ? 0.55 : 1.0,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(t.trainNumber, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: theme.colorScheme.primary)),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(t.trainName, maxLines: 1, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                ),
                InkWell(
                  onTap: () => _viewRoute(context, t.trainNumber),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Icon(Icons.route_rounded, size: 20, color: theme.colorScheme.primary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                timeBlock(t.fromTime, t.fromStationCode),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      children: [
                        Text(t.travelTime, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: muted)),
                        Row(
                          children: [
                            Expanded(child: Divider(height: 6, color: theme.dividerColor)),
                            Icon(Icons.arrow_forward_rounded, size: 12, color: muted),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                timeBlock(t.toTime, t.toStationCode,
                    suffix: t.arrivalDayOffset > 0 ? '+${t.arrivalDayOffset}' : null, align: CrossAxisAlignment.end),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _buildRunningDays(context, t.runningDays),
                      if (!runs) badge('not_running_on_date'.tr(), AppTheme.statusCancelled),
                      if (hasDeparted) badge('departed'.tr(), theme.colorScheme.error),
                    ],
                  ),
                ),
                if (t.distance.isNotEmpty)
                  Text('distance_km'.tr(args: [t.distance]), style: TextStyle(fontSize: 11, color: muted)),
              ],
            ),
            if (stationMismatch) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(Icons.info_outline, size: 13, color: theme.colorScheme.tertiary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'note_train_runs'.tr(args: [t.fromStationCode, t.toStationCode]),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: theme.colorScheme.tertiary),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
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

                      return _buildTrainCard(context, t, i, runsOnSelectedDate, hasDeparted, stationMismatch);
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
