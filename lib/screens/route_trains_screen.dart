import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reservation.dart';
import '../services/api_service.dart';
import '../services/reservation_service.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import '../widgets/train_fare_card.dart';
import 'train_fare_detail_screen.dart';

/// Every train that runs from [from] to [to] on [date], one card each.
class RouteTrainsScreen extends StatefulWidget {
  final String from;
  final String to;
  final DateTime date;

  const RouteTrainsScreen({super.key, required this.from, required this.to, required this.date});

  @override
  State<RouteTrainsScreen> createState() => _RouteTrainsScreenState();
}

class _RouteTrainsScreenState extends State<RouteTrainsScreen> {
  late final ReservationService _svc = ReservationService(context.read<ApiService>());
  List<TrainBetween>? _trains;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _trains = null;
      _error = null;
    });
    try {
      final all = await _svc.between(widget.from, widget.to);
      if (!mounted) return;
      final running = all.where((t) => t.runsOn(widget.date)).toList()
        ..sort((a, b) => (a.departure ?? '99:99').compareTo(b.departure ?? '99:99'));
      setState(() => _trains = running);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.isDataNotAvailable ? 'sf_no_trains'.tr() : e.message);
    }
  }

  String _stationName(String code) {
    final t = _trains;
    final fallback = t != null && t.isNotEmpty ? (t.first.fromCode == code ? t.first.fromName : t.first.toName) : code;
    return StationLookupService.instance.stationName(code, fallback, context.locale.languageCode);
  }

  void _openDetails(TrainBetween t, String? cls) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => TrainFareDetailScreen(
        trainNo: t.number,
        trainName: t.name,
        from: t.fromCode,
        fromName: t.fromName,
        to: t.toCode,
        toName: t.toName,
        date: widget.date,
        initialClass: cls,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    final trains = _trains;
    return Scaffold(
      appBar: AppBar(title: Text('seats_fare_title'.tr())),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_stationName(widget.from)}  →  ${_stationName(widget.to)}', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 2),
                  Text(
                    [
                      '${L10n.weekdayShort(widget.date.weekday)}, ${L10n.dayMonth(widget.date)}',
                      if (trains != null) 'sf_trains_count'.tr(args: ['${trains.length}']),
                    ].join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            Expanded(child: _body(theme, trains)),
          ],
        ),
      ),
    );
  }

  Widget _body(ThemeData theme, List<TrainBetween>? trains) {
    if (_error != null) return _message(theme, Icons.info_outline_rounded, _error!, retry: true);
    if (trains == null) return const Center(child: CircularProgressIndicator());
    if (trains.isEmpty) return _message(theme, Icons.train_outlined, 'sf_no_trains'.tr());
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: trains.length + 1,
      itemBuilder: (_, i) {
        if (i == trains.length) {
          return Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text('sf_disclaimer'.tr(), style: theme.textTheme.bodySmall),
          );
        }
        final t = trains[i];
        return TrainFareCard(
          key: ValueKey('${t.number}-${widget.date}'),
          train: t,
          date: widget.date,
          onOpenDetails: (cls, classes) => _openDetails(t, cls),
        );
      },
    );
  }

  Widget _message(ThemeData theme, IconData icon, String text, {bool retry = false}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: AppTheme.mutedColor(context)),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
              if (retry) ...[
                const SizedBox(height: 12),
                OutlinedButton(onPressed: _load, child: Text('retry'.tr())),
              ],
            ],
          ),
        ),
      );
}
