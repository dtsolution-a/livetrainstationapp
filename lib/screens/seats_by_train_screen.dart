import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reservation.dart';
import '../services/api_service.dart';
import '../services/reservation_service.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import '../widgets/premium_card.dart';
import '../widgets/run_days_strip.dart';
import '../widgets/stop_picker_sheet.dart';
import '../widgets/train_field.dart';
import 'train_fare_detail_screen.dart';

/// Search by train: type the train number, then pick where to get on and off
/// (only stops on that train's route) and a date (only days it actually runs).
class SeatsByTrainScreen extends StatefulWidget {
  const SeatsByTrainScreen({super.key});

  @override
  State<SeatsByTrainScreen> createState() => _SeatsByTrainScreenState();
}

class _SeatsByTrainScreenState extends State<SeatsByTrainScreen> {
  static const _horizonDays = 120;

  late final ReservationService _svc = ReservationService(context.read<ApiService>());
  Timer? _debounce;
  int _gen = 0;

  String _trainNo = '';
  TrainBasics? _train;
  bool _loading = false;
  String? _error;

  TrainStop? _board;
  TrainStop? _drop;
  DateTime? _date;

  String get _lang => context.locale.languageCode;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  // ------------------------------------------------------------------ logic

  bool _runs(DateTime d) {
    final t = _train;
    final b = _board;
    if (t == null || b == null) return false;
    return trainRunsOn(t.runDays, d, boardingDay: b.day);
  }

  /// The first [count] dates from today (or [from]) on which the train runs from the chosen boarding stop.
  List<DateTime> _runningDates({int count = 4, DateTime? from}) {
    final out = <DateTime>[];
    var d = from ?? _today();
    for (var i = 0; i < _horizonDays && out.length < count; i++) {
      if (_runs(d)) out.add(d);
      d = d.add(const Duration(days: 1));
    }
    return out;
  }

  void _fixDate() {
    final d = _date;
    if (d != null && _runs(d) && !d.isBefore(_today())) return;
    final next = _runningDates(count: 1);
    _date = next.isEmpty ? null : next.first;
  }

  void _onTrainTyped(String value) {
    _trainNo = value.trim();
    _debounce?.cancel();
    if (_trainNo.length != 5) {
      setState(() {
        _train = null;
        _error = null;
        _loading = false;
        _board = _drop = null;
        _date = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), _loadTrain);
  }

  Future<void> _loadTrain() async {
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final t = await _svc.basics(_trainNo);
      if (!mounted || gen != _gen) return;
      await StationLookupService.instance.preload(_lang);
      final stops = t.passengerStops;
      setState(() {
        _train = t;
        _board = stops.isEmpty ? null : stops.first;
        _drop = stops.length < 2 ? null : stops.last;
        _fixDate();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _train = null;
        _loading = false;
        _error = e.isDataNotAvailable ? 'sf_err_class'.tr() : e.message;
      });
    }
  }

  String _name(TrainStop s) => StationLookupService.instance.stationName(s.code, s.name, _lang);

  Future<void> _pickBoard() async {
    final stops = _train!.passengerStops;
    final choices = stops.sublist(0, stops.length - 1);
    final s = await showStopPicker(context, title: 'sf_boarding'.tr(), stops: choices, selectedCode: _board?.code);
    if (s == null) return;
    setState(() {
      _board = s;
      final bi = stops.indexWhere((x) => x.code == s.code);
      final di = _drop == null ? -1 : stops.indexWhere((x) => x.code == _drop!.code);
      if (di <= bi) _drop = stops.last;
      _fixDate();
    });
  }

  Future<void> _pickDrop() async {
    final stops = _train!.passengerStops;
    final bi = stops.indexWhere((x) => x.code == _board?.code);
    final choices = stops.sublist(bi + 1);
    final s = await showStopPicker(context, title: 'sf_dropping'.tr(), stops: choices, selectedCode: _drop?.code);
    if (s != null) setState(() => _drop = s);
  }

  Future<void> _pickDate() async {
    final today = _today();
    final first = _runningDates(count: 1);
    if (first.isEmpty) return;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? first.first,
      firstDate: today,
      lastDate: today.add(const Duration(days: _horizonDays)),
      selectableDayPredicate: _runs,
    );
    if (picked != null) setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  void _check() {
    final t = _train;
    final b = _board;
    final d = _drop;
    final date = _date;
    if (t == null || b == null || d == null || date == null) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TrainFareDetailScreen(
        trainNo: t.number,
        trainName: t.name,
        from: b.code,
        fromName: b.name,
        to: d.code,
        toName: d.name,
        date: date,
      ),
    ));
  }

  // --------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = _train;
    return Scaffold(
      appBar: AppBar(title: Text('sf_by_train'.tr())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            PremiumCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TrainField(label: 'train_no_name'.tr(), initialValue: _trainNo, onChanged: _onTrainTyped),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 16),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline_rounded, color: AppTheme.statusWaitlist),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_error!, style: theme.textTheme.bodyMedium)),
                        ],
                      ),
                    ),
                  if (t != null && !_loading) ..._details(theme, t),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _details(ThemeData theme, TrainBasics t) {
    final board = _board;
    final drop = _drop;
    final date = _date;
    final dates = _runningDates();
    final muted = AppTheme.mutedColor(context);
    return [
      const SizedBox(height: 12),
      Text('${t.number} · ${StationLookupService.instance.trainName(t.number, t.name, _lang)}', style: theme.textTheme.titleMedium),
      const SizedBox(height: 10),
      RunDaysStrip(days: t.runDays),
      const SizedBox(height: 16),
      _stopTile(theme, 'sf_boarding'.tr(), board, Icons.trip_origin_rounded, _pickBoard),
      const SizedBox(height: 10),
      _stopTile(theme, 'sf_dropping'.tr(), drop, Icons.place_rounded, _pickDrop),
      const SizedBox(height: 16),
      Text('journey_date'.tr(), style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      if (dates.isEmpty)
        Text('sf_no_trains'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: muted))
      else
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final d in dates)
              ChoiceChip(
                label: Text('${L10n.weekdayShort(d.weekday)}, ${L10n.dayMonth(d)}'),
                selected: date == d,
                onSelected: (_) => setState(() => _date = d),
              ),
            ChoiceChip(
              avatar: const Icon(Icons.calendar_month_rounded, size: 18),
              label: Text(date != null && !dates.contains(date)
                  ? '${L10n.weekdayShort(date.weekday)}, ${L10n.dayMonth(date)}'
                  : 'select_date'.tr()),
              selected: date != null && !dates.contains(date),
              onSelected: (_) => _pickDate(),
            ),
          ],
        ),
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: (board != null && drop != null && date != null) ? _check : null,
          icon: const Icon(Icons.search_rounded),
          label: Text('sf_check'.tr()),
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
      ),
    ];
  }

  Widget _stopTile(ThemeData theme, String label, TrainStop? stop, IconData icon, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor(context)),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: theme.textTheme.bodySmall),
                  const SizedBox(height: 2),
                  Text(
                    stop == null ? 'sf_select_station'.tr() : '${stop.code} · ${_name(stop)}',
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: theme.hintColor),
          ],
        ),
      ),
    );
  }
}
