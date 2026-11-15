import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reservation.dart';
import '../services/api_service.dart';
import '../services/reservation_service.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import '../utils/seat_status.dart';
import '../widgets/premium_card.dart';

/// Everything about one train between two stations on one date: seat status for
/// the next 14 days and the fare breakup, per class and quota.
class TrainFareDetailScreen extends StatefulWidget {
  final String trainNo;
  final String trainName;
  final String from;
  final String fromName;
  final String to;
  final String toName;
  final DateTime date;
  final String? initialClass;

  /// 0 = seats, 1 = fare.
  final int initialTab;

  const TrainFareDetailScreen({
    super.key,
    required this.trainNo,
    required this.trainName,
    required this.from,
    required this.fromName,
    required this.to,
    required this.toName,
    required this.date,
    this.initialClass,
    this.initialTab = 0,
  });

  @override
  State<TrainFareDetailScreen> createState() => _TrainFareDetailScreenState();
}

class _TrainFareDetailScreenState extends State<TrainFareDetailScreen> {
  static const _quotas = ['GN', 'TQ', 'PT', 'LD', 'SS'];
  static const _classOrder = ['3A', 'SL', 'CC', '2S', '2A', '1A', '3E', 'EC'];

  late final ReservationService _svc = ReservationService(context.read<ApiService>());
  int _gen = 0;

  List<String> _classes = const [];
  String? _class;
  String _quota = 'GN';
  late int _tab = widget.initialTab;

  bool _loading = true;
  String? _error;
  SeatCalendar? _seats;
  FareQuote? _fare;

  String get _lang => context.locale.languageCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    try {
      final b = await _svc.basics(widget.trainNo);
      if (!mounted) return;
      _classes = b.classes;
      final wanted = widget.initialClass;
      _class = (wanted != null && b.classes.contains(wanted))
          ? wanted
          : _classOrder.firstWhere(b.classes.contains, orElse: () => b.classes.isEmpty ? '' : b.classes.first);
      if (_class!.isEmpty) _class = null;
      if (_class == null) {
        setState(() {
          _loading = false;
          _error = 'sf_err_class'.tr();
        });
        return;
      }
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.isDataNotAvailable ? 'sf_err_class'.tr() : e.message;
      });
    }
  }

  Future<void> _load() async {
    final cls = _class;
    if (cls == null) return;
    final gen = ++_gen;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _svc.seats(trainNo: widget.trainNo, from: widget.from, to: widget.to, date: widget.date, classCode: cls, quota: _quota),
        _svc.fare(trainNo: widget.trainNo, from: widget.from, to: widget.to, date: widget.date, classCode: cls, quota: _quota),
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lookup = StationLookupService.instance;
    return Scaffold(
      appBar: AppBar(title: Text('seats_fare_title'.tr())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            PremiumCard(
              margin: EdgeInsets.zero,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${widget.trainNo} · ${lookup.trainName(widget.trainNo, widget.trainName, _lang)}',
                      style: theme.textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(
                    '${lookup.stationName(widget.from, widget.fromName, _lang)}  →  ${lookup.stationName(widget.to, widget.toName, _lang)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 2),
                  Text('${L10n.weekdayShort(widget.date.weekday)}, ${L10n.dayMonth(widget.date)} ${widget.date.year}',
                      style: theme.textTheme.bodySmall),
                  if (_classes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text('class'.tr(), style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    _classChips(theme),
                  ],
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
                                    _load();
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _results(theme),
          ],
        ),
      ),
    );
  }

  Widget _classChips(ThemeData theme) {
    final descKey = 'cls_$_class';
    final desc = _class == null ? descKey : descKey.tr();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final c in _classes)
              ChoiceChip(
                label: Text(c),
                selected: _class == c,
                onSelected: (_) {
                  setState(() => _class = c);
                  _load();
                },
              ),
          ],
        ),
        if (_class != null && desc != descKey)
          Padding(padding: const EdgeInsets.only(top: 6), child: Text(desc, style: theme.textTheme.bodySmall)),
      ],
    );
  }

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
                    color: DateUtils.isSameDay(d.date, widget.date) ? theme.colorScheme.primary : AppTheme.borderColor(context),
                    width: DateUtils.isSameDay(d.date, widget.date) ? 1.5 : 1,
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
                            color: seatStatusColor(d).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            seatStatusText(d),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelLarge?.copyWith(color: seatStatusColor(d), fontWeight: FontWeight.w800),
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
          Text('₹${formatInr(fare.total)}', style: theme.textTheme.displayMedium?.copyWith(color: theme.colorScheme.primary)),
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
