import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reservation.dart';
import '../services/api_service.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import '../widgets/premium_card.dart';
import '../widgets/station_field.dart';
import '../widgets/train_field.dart';

/// Seat availability + fare for one train, with as little typing as possible:
/// pick a train and everything else is pre-filled (its end stations, a class it
/// really runs, today's date) and the answer appears straight away. Changing the
/// class, date or quota refreshes it; changing a station needs a tap on the button.
class SeatsFareScreen extends StatefulWidget {
  /// 0 = seats, 1 = fare. Both are always loaded together; this is the tab shown first.
  final int initialTab;

  const SeatsFareScreen({super.key, this.initialTab = 0});

  @override
  State<SeatsFareScreen> createState() => _SeatsFareScreenState();
}

class _SeatsFareScreenState extends State<SeatsFareScreen> {
  static const _quotas = ['GN', 'TQ', 'PT', 'LD', 'SS'];
  static const _classOrder = ['3A', 'SL', 'CC', '2S', '2A', '1A', '3E', 'EC'];

  Timer? _debounce;
  int _gen = 0; // ignores answers that arrive after the user changed something

  String _trainNo = '';
  TrainBasics? _train;
  String _from = '';
  String _to = '';
  int _fromRev = 0; // bumped to rebuild the station fields when we fill them in
  int _toRev = 0;
  String _fromInitial = '';
  String _toInitial = '';

  DateTime _date = _today();
  String? _class;
  String _quota = 'GN';
  late int _tab = widget.initialTab;

  bool _loading = false;
  String? _error;
  SeatCalendar? _seats;
  FareQuote? _fare;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String get _lang => context.locale.languageCode;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------- loading

  void _onTrainTyped(String value) {
    _trainNo = value.trim();
    _debounce?.cancel();
    if (_trainNo.length != 5) {
      setState(() {
        _train = null;
        _seats = null;
        _fare = null;
        _error = null;
        _loading = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), _loadTrain);
  }

  Future<void> _loadTrain() async {
    final gen = ++_gen;
    final api = context.read<ApiService>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final t = await api.getTrainBasics(_trainNo);
      if (!mounted || gen != _gen) return;
      await StationLookupService.instance.preload(_lang);
      setState(() {
        _train = t;
        _from = t.sourceCode;
        _to = t.destinationCode;
        _fromInitial = _stationLabel(t.sourceCode, t.sourceName);
        _toInitial = _stationLabel(t.destinationCode, t.destinationName);
        _fromRev++;
        _toRev++;
        _class = _pickClass(t.classes);
        _loading = false;
      });
      await _check(keepGen: true);
    } on ApiException catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _train = null;
        _loading = false;
        _error = e.isDataNotAvailable ? 'sf_err_class'.tr() : e.message;
      });
    }
  }

  String _stationLabel(String code, String name) =>
      '$code - ${StationLookupService.instance.stationName(code, name, _lang)}';

  String? _pickClass(List<String> classes) {
    if (classes.isEmpty) return null;
    if (_class != null && classes.contains(_class)) return _class;
    return _classOrder.firstWhere(classes.contains, orElse: () => classes.first);
  }

  Future<void> _check({bool keepGen = false}) async {
    final train = _train;
    final cls = _class;
    if (train == null || cls == null || _from.isEmpty || _to.isEmpty) return;
    final gen = keepGen ? _gen : ++_gen;
    final api = context.read<ApiService>();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        api.getSeatCalendar(trainNo: train.number, from: _from, to: _to, date: _date, classCode: cls, quota: _quota),
        api.getFareQuote(trainNo: train.number, from: _from, to: _to, date: _date, classCode: cls, quota: _quota),
      ]);
      if (!mounted || gen != _gen) return;
      setState(() {
        _seats = results[0] as SeatCalendar;
        _fare = results[1] as FareQuote;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || gen != _gen) return;
      setState(() {
        _seats = null;
        _fare = null;
        _loading = false;
        _error = e.isDataNotAvailable ? 'sf_err_class'.tr() : e.message;
      });
    }
  }

  // -------------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('seats_fare_title'.tr())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _form(theme),
            const SizedBox(height: 16),
            _results(theme),
          ],
        ),
      ),
    );
  }

  Widget _form(ThemeData theme) {
    final train = _train;
    return PremiumCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TrainField(label: 'train_no_name'.tr(), initialValue: _trainNo, onChanged: _onTrainTyped),
          if (train != null) ...[
            const SizedBox(height: 10),
            Text(
              '${train.number} · ${StationLookupService.instance.trainName(train.number, train.name, _lang)}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            StationField(
              key: ValueKey('from$_fromRev'),
              label: 'from_station'.tr(),
              initialValue: _fromInitial,
              onChanged: (v) => _from = v,
            ),
            const SizedBox(height: 12),
            StationField(
              key: ValueKey('to$_toRev'),
              label: 'to_station'.tr(),
              initialValue: _toInitial,
              onChanged: (v) => _to = v,
            ),
            const SizedBox(height: 16),
            _label(theme, 'journey_date'.tr()),
            _dateChips(theme),
            const SizedBox(height: 16),
            _label(theme, 'class'.tr()),
            _classChips(theme, train.classes),
            Theme(
              data: theme.copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 4),
                title: Text('sf_more_options'.tr(), style: theme.textTheme.titleMedium),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final q in _quotas)
                          ChoiceChip(
                            label: Text('quota_${q.toLowerCase()}'.tr()),
                            selected: _quota == q,
                            onSelected: (_) {
                              setState(() => _quota = q);
                              _check();
                            },
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loading ? null : _check,
                icon: const Icon(Icons.search_rounded),
                label: Text('sf_check'.tr()),
                style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
          ] else if (!_loading && _error == null) ...[
            const SizedBox(height: 12),
            Text('sf_pick_train'.tr(), style: theme.textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _label(ThemeData theme, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text, style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
      );

  Widget _dateChips(ThemeData theme) {
    final today = _today();
    final tomorrow = today.add(const Duration(days: 1));
    final isCustom = _date != today && _date != tomorrow;
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        ChoiceChip(
          label: Text('today'.tr()),
          selected: _date == today,
          onSelected: (_) => _setDate(today),
        ),
        ChoiceChip(
          label: Text('tomorrow'.tr()),
          selected: _date == tomorrow,
          onSelected: (_) => _setDate(tomorrow),
        ),
        ChoiceChip(
          avatar: const Icon(Icons.calendar_month_rounded, size: 18),
          label: Text(isCustom ? '${L10n.weekdayShort(_date.weekday)}, ${L10n.dayMonth(_date)}' : 'select_date'.tr()),
          selected: isCustom,
          onSelected: (_) async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _date,
              firstDate: today,
              lastDate: today.add(const Duration(days: 120)),
            );
            if (picked != null) _setDate(DateTime(picked.year, picked.month, picked.day));
          },
        ),
      ],
    );
  }

  void _setDate(DateTime d) {
    setState(() => _date = d);
    _check();
  }

  Widget _classChips(ThemeData theme, List<String> classes) {
    if (classes.isEmpty) return Text('sf_err_class'.tr(), style: theme.textTheme.bodySmall);
    final descKey = 'cls_$_class';
    final desc = _class == null ? descKey : descKey.tr();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in classes)
              ChoiceChip(
                label: Text(c),
                selected: _class == c,
                onSelected: (_) {
                  setState(() => _class = c);
                  _check();
                },
              ),
          ],
        ),
        if (_class != null && desc != descKey)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(desc, style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }

  // --------------------------------------------------------------- results

  Widget _results(ThemeData theme) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return PremiumCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, color: AppTheme.statusWaitlist),
            const SizedBox(width: 12),
            Expanded(child: Text(_error!, style: theme.textTheme.bodyMedium)),
          ],
        ),
      );
    }
    if (_seats == null || _fare == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, icon: const Icon(Icons.event_seat_rounded), label: Text('tab_seats'.tr())),
            ButtonSegment(value: 1, icon: const Icon(Icons.currency_rupee_rounded), label: Text('tab_fare'.tr())),
          ],
          selected: {_tab},
          onSelectionChanged: (s) => setState(() => _tab = s.first),
          showSelectedIcon: false,
        ),
        const SizedBox(height: 12),
        if (_tab == 0) _seatList(theme, _seats!) else _fareCard(theme, _fare!),
        const SizedBox(height: 12),
        Text('sf_disclaimer'.tr(), style: theme.textTheme.bodySmall),
      ],
    );
  }

  Color _kindColor(SeatDay d) {
    switch (d.kind) {
      case SeatKind.available:
        return AppTheme.statusConfirmed;
      case SeatKind.rac:
        return AppTheme.statusWaitlist;
      case SeatKind.waitlist:
        return (d.count ?? 999) <= 30 ? AppTheme.statusWaitlist : AppTheme.statusCancelled;
      case SeatKind.other:
        return AppTheme.statusNeutral;
    }
  }

  String _statusText(SeatDay d) {
    final n = d.count;
    switch (d.kind) {
      case SeatKind.available:
        return n != null ? 'st_available'.tr(args: ['$n']) : d.rawStatus;
      case SeatKind.rac:
        return n != null ? 'st_rac'.tr(args: ['$n']) : d.rawStatus;
      case SeatKind.waitlist:
        return n != null ? 'st_waitlist'.tr(args: ['$n']) : d.rawStatus;
      case SeatKind.other:
        final raw = d.rawStatus.toUpperCase();
        if (raw.isEmpty || raw.contains('REGRET') || raw.contains('NOT AVAILABLE')) return 'st_not_available'.tr();
        return d.rawStatus;
    }
  }

  Widget _seatList(ThemeData theme, SeatCalendar cal) {
    final muted = AppTheme.mutedColor(context);
    return PremiumCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text('sf_by_date'.tr(), style: theme.textTheme.titleMedium),
          ),
          for (final d in cal.days)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: DateUtils.isSameDay(d.date, _date) ? theme.colorScheme.primary : AppTheme.borderColor(context),
                    width: DateUtils.isSameDay(d.date, _date) ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 92,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(L10n.dayMonth(d.date), style: theme.textTheme.titleMedium),
                          Text(L10n.weekdayShort(d.date.weekday), style: theme.textTheme.bodySmall?.copyWith(color: muted)),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _kindColor(d).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _statusText(d),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(color: _kindColor(d), fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _fareLabel(FareItem item) => switch (item) {
        FareItem.base => 'fare_base'.tr(),
        FareItem.reservation => 'fare_reservation'.tr(),
        FareItem.superfast => 'fare_superfast'.tr(),
        FareItem.tatkal => 'fare_tatkal'.tr(),
        FareItem.dynamic => 'fare_dynamic'.tr(),
        FareItem.catering => 'fare_catering'.tr(),
        FareItem.gst => 'fare_gst'.tr(),
        FareItem.other => 'fare_other'.tr(),
      };

  Widget _fareCard(ThemeData theme, FareQuote fare) {
    final muted = AppTheme.mutedColor(context);
    Widget row(String label, String value, {bool bold = false}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(child: Text(label, style: bold ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium)),
              Text('₹$value', style: bold ? theme.textTheme.titleMedium : theme.textTheme.bodyMedium),
            ],
          ),
        );

    return PremiumCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('fare_total'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: muted)),
          const SizedBox(height: 2),
          Text(
            '₹${formatInr(fare.total)}',
            style: theme.textTheme.displayMedium?.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (_class != null) _class!,
              'quota_${_quota.toLowerCase()}'.tr(),
              if (fare.distanceKm > 0) 'distance_km'.tr(args: [fare.distanceKm.toStringAsFixed(0)]),
            ].join(' · '),
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          const SizedBox(height: 12),
          const Divider(height: 1),
          const SizedBox(height: 6),
          for (final l in fare.lines) row(_fareLabel(l.item), formatInr(l.amount)),
          const Divider(height: 20),
          row('fare_total'.tr(), formatInr(fare.total), bold: true),
        ],
      ),
    );
  }
}
