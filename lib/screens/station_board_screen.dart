import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/search_result.dart';
import '../models/station_board.dart';
import '../services/api_service.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import '../utils/time_formatter.dart';
import '../widgets/premium_button.dart';
import '../widgets/premium_card.dart';
import '../widgets/station_field.dart';
import 'live_screen.dart';

/// Live departure/arrival board for a station: every train due in the next
/// 2-8 hours with platform, delay and live status.
class StationBoardScreen extends StatefulWidget {
  final String? initialCode;

  const StationBoardScreen({super.key, this.initialCode});

  @override
  State<StationBoardScreen> createState() => _StationBoardScreenState();
}

class _StationBoardScreenState extends State<StationBoardScreen> {
  static const _hourOptions = [2, 4, 6, 8];

  String _code = '';
  String _to = ''; // optional destination: keep only trains that go there
  // Trains between _code and the destination used for the last load (by number).
  Map<String, TrainSearchResult>? _toTrains;
  String _toLoaded = '';
  int _hours = 4;
  bool _loading = false;
  bool _showDeparted = true;
  String? _error;
  StationBoard? _board;
  Map<String, String> _names = {};
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _code = (widget.initialCode ?? '').trim().toUpperCase();
    if (_code.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (_code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('board_pick_station'.tr())));
      return;
    }
    FocusScope.of(context).unfocus();
    if (!silent) setState(() { _loading = true; _error = null; });

    final api = context.read<ApiService>();
    final lang = context.locale.languageCode;
    try {
      final board = await api.getStationBoard(_code, _hours);
      final to = _to.trim().toUpperCase();
      Map<String, TrainSearchResult>? toTrains;
      if (to.isNotEmpty) {
        final between = await api.searchTrainBetweenStations(_code, to);
        toTrains = {for (final t in between) t.trainNumber: t};
      }
      final now = DateTime.now();
      board.trains.sort((a, b) => a.sortTime(now).compareTo(b.sortTime(now)));
      final names = await StationLookupService.instance.stationNames(
        [...board.trains.expand((t) => [t.sourceCode, t.destinationCode]), if (to.isNotEmpty) to],
        lang,
      );
      if (!mounted) return;
      setState(() { _board = board; _names = names; _toTrains = toTrains; _toLoaded = to; _error = null; _loading = false; });
      _refreshTimer?.cancel();
      _refreshTimer = Timer(const Duration(seconds: 60), () => _load(silent: true));
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    } catch (_) {
      if (mounted) setState(() { _error = 'err_generic'.tr(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('station_board_title'.tr()), centerTitle: false),
      body: RefreshIndicator(
        onRefresh: () => _load(silent: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            PremiumCard(
              margin: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StationField(
                    label: 'search_station'.tr(),
                    hint: 'enter_station_name'.tr(),
                    initialValue: _code,
                    onChanged: (v) => _code = v,
                    onVoicePicked: _load, // say the station and the board loads
                  ),
                  const SizedBox(height: 12),
                  StationField(
                    label: 'to_station'.tr(),
                    hint: 'board_to_optional'.tr(),
                    onChanged: (v) => _to = v,
                    onVoicePicked: () {
                      if (_code.isNotEmpty) _load(); // destination spoken after the station: filter right away
                    },
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: _hourOptions.map((h) {
                      final selected = h == _hours;
                      return ChoiceChip(
                        label: Text('board_hours'.tr(args: ['$h'])),
                        selected: selected,
                        selectedColor: theme.colorScheme.primary,
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : theme.textTheme.bodyMedium?.color,
                          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (_) {
                          setState(() => _hours = h);
                          if (_board != null) _load();
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: PremiumButton(
                      text: 'board_show'.tr(),
                      icon: Icons.departure_board_rounded,
                      isLoading: _loading,
                      onPressed: _load,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._buildResult(theme),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildResult(ThemeData theme) {
    final muted = AppTheme.mutedColor(context);
    if (_error != null) {
      return [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.statusCancelled.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(_error!, style: const TextStyle(color: AppTheme.statusCancelled, fontWeight: FontWeight.w600)),
        ),
      ];
    }
    final board = _board;
    if (board == null) {
      return [
        if (!_loading)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Icon(Icons.departure_board_rounded, size: 56, color: muted),
                const SizedBox(height: 12),
                Text('board_hint'.tr(), textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
              ],
            ),
          ),
      ];
    }
    // Trains that have already left are hidden unless the user asks for them.
    final toTrains = _toTrains;
    final trains = board.trains
        .where((t) => _showDeparted || t.liveType != 'departed')
        .where((t) => toTrains == null || toTrains.containsKey(t.number))
        .toList();
    return [
      Row(
        children: [
          Expanded(
            child: Text(
              '${board.name} (${board.code})',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Text('board_count'.tr(args: ['${trains.length}']), style: theme.textTheme.labelLarge?.copyWith(color: muted)),
        ],
      ),
      const SizedBox(height: 12),
      if (trains.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Center(child: Text('board_none'.tr(), style: theme.textTheme.bodyMedium?.copyWith(color: muted))),
        ),
      ...trains.map((t) => _trainTile(theme, t, muted, toTrains?[t.number])),
    ];
  }

  ({String label, Color color}) _status(BoardTrain t) {
    switch (t.liveType) {
      case 'at-station':
        return (label: 'st_at_station'.tr(), color: AppTheme.statusConfirmed);
      case 'departed':
        return (label: 'departed'.tr(), color: AppTheme.mutedColor(context));
      case 'upcoming':
        return (label: 'upcoming'.tr(), color: AppTheme.deepTeal);
      default:
        return (label: 'st_scheduled'.tr(), color: AppTheme.mutedColor(context));
    }
  }

  /// Scheduled time, and when the train is late the new expected time beside
  /// it (scheduled one struck through) so the real time is what stands out.
  Widget _timeBlock(ThemeData theme, String label, String? scheduled, String? expectedIso, int delay, Color muted) {
    final late = delay > 0 && scheduled != null;
    String? expected;
    if (late) {
      if (expectedIso != null) {
        expected = TimeFormatter.format12Hour(expectedIso);
      } else {
        // No live estimate: shift the timetable time by the reported delay.
        final p = scheduled.split(':');
        final h = int.tryParse(p[0]), m = int.tryParse(p.length > 1 ? p[1] : '');
        if (h != null && m != null) {
          final t = DateTime(2000, 1, 1, h, m).add(Duration(minutes: delay));
          expected = TimeFormatter.format12Hour('${t.hour}:${t.minute.toString().padLeft(2, '0')}');
        }
      }
    }
    final lateColor = delay > 30 ? AppTheme.statusCancelled : Colors.orange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: muted, fontWeight: FontWeight.w600)),
        if (expected != null) ...[
          Text(expected, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: lateColor)),
          Text(
            TimeFormatter.format12Hour(scheduled!),
            style: TextStyle(fontSize: 11, color: muted, decoration: TextDecoration.lineThrough),
          ),
        ] else
          Text(
            scheduled == null ? '--' : TimeFormatter.format12Hour(scheduled),
            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
      ],
    );
  }

  Widget _trainTile(ThemeData theme, BoardTrain t, Color muted, TrainSearchResult? toMatch) {
    final status = _status(t);
    final late = t.delayMinutes > 0;
    final from = _names[t.sourceCode] ?? t.sourceCode;
    final to = _names[t.destinationCode] ?? t.destinationCode;

    return PremiumCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => LiveScreen(initialMode: 'train', initialQuery: t.number, boardStationCode: _board?.code),
      )),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(t.number, style: TextStyle(fontWeight: FontWeight.bold, color: theme.colorScheme.primary)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(t.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${'board_from'.tr(args: [from])}  ·  ${'board_to'.tr(args: [to])}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: muted),
          ),
          if (toMatch != null && toMatch.toTime.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'board_reaches'.tr(args: [_names[_toLoaded] ?? toMatch.toStationName, TimeFormatter.format12Hour(toMatch.toTime)]),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: theme.colorScheme.primary),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              _timeBlock(theme, 'arr_short'.tr(), t.arrival, t.expectedArrival, t.delayMinutes, muted),
              const SizedBox(width: 24),
              _timeBlock(theme, 'dep_short'.tr(), t.departure, t.expectedDeparture, t.delayMinutes, muted),
              const Spacer(),
              if (t.platform != null)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.borderColor(context).withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('pf_n'.tr(args: [t.platform!]), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(status.label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: status.color)),
                  Text(
                    late ? L10n.late(t.delayMinutes) : 'on_time'.tr(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: late ? (t.delayMinutes > 30 ? AppTheme.statusCancelled : Colors.orange) : AppTheme.statusConfirmed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
