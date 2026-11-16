import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/reservation.dart';
import '../services/api_service.dart';
import '../services/reservation_service.dart';
import '../services/station_lookup_service.dart';
import '../theme/app_theme.dart';
import '../utils/l10n.dart';
import 'premium_card.dart';
import 'station_field.dart';
import 'train_fare_card.dart';

/// "By route": From, To and a date; every train that runs between them that day
/// is listed right below as a card. After searching, the form folds into a one-line
/// summary so the results get the screen.
class SeatsRoutePanel extends StatefulWidget {
  const SeatsRoutePanel({super.key});

  @override
  State<SeatsRoutePanel> createState() => _SeatsRoutePanelState();
}

class _SeatsRoutePanelState extends State<SeatsRoutePanel> with AutomaticKeepAliveClientMixin {
  late final ReservationService _svc = ReservationService(context.read<ApiService>());

  String _from = '';
  String _to = '';
  String _fromInitial = '';
  String _toInitial = '';
  int _rev = 0; // bumped on swap so the two fields rebuild with the new text
  DateTime _date = _today();

  bool _editing = true;
  bool _loading = false;
  String? _error;
  List<TrainBetween>? _trains;

  // What the results on screen were searched with.
  String _sFrom = '';
  String _sTo = '';
  DateTime _sDate = _today();

  @override
  bool get wantKeepAlive => true;

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String get _lang => context.locale.languageCode;

  void _swap() {
    setState(() {
      final c = _from;
      _from = _to;
      _to = c;
      final i = _fromInitial;
      _fromInitial = _toInitial;
      _toInitial = i;
      _rev++;
    });
  }

  Future<void> _find() async {
    if (_from.length < 2 || _to.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('please_enter_both_stations'.tr())));
      return;
    }
    if (_from == _to) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('sf_same_station'.tr())));
      return;
    }
    FocusScope.of(context).unfocus();
    final from = _from, to = _to, date = _date;
    setState(() {
      _editing = false;
      _loading = true;
      _error = null;
      _trains = null;
      _sFrom = from;
      _sTo = to;
      _sDate = date;
    });
    try {
      final all = await _svc.between(from, to);
      if (!mounted || from != _sFrom || to != _sTo || date != _sDate) return;
      final running = all.where((t) => t.runsOn(date)).toList()
        ..sort((a, b) => (a.departure ?? '99:99').compareTo(b.departure ?? '99:99'));
      setState(() {
        _trains = running;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || from != _sFrom || to != _sTo || date != _sDate) return;
      setState(() {
        _loading = false;
        _error = e.isDataNotAvailable ? 'sf_no_trains'.tr() : e.message;
      });
    }
  }

  String _name(String code) {
    final t = _trains;
    var fallback = code;
    if (t != null && t.isNotEmpty) fallback = t.first.fromCode == code ? t.first.fromName : t.first.toName;
    return StationLookupService.instance.stationName(code, fallback, _lang);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final trains = _trains;
    final showResults = !_editing || trains != null || _loading || _error != null;
    final count = showResults && trains != null && trains.isNotEmpty ? trains.length : 0;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: 1 + (showResults ? count + 1 : 0),
      itemBuilder: (_, i) {
        if (i == 0) return _editing ? _form(theme) : _summary(theme);
        if (!showResults) return const SizedBox.shrink();
        if (i == 1 && count == 0) return _status(theme, trains);
        if (i - 1 < count) {
          final t = trains![i - 1];
          return TrainFareCard(key: ValueKey('${t.number}-$_sFrom-$_sTo-$_sDate'), train: t, date: _sDate);
        }
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text('sf_disclaimer'.tr(), style: theme.textTheme.bodySmall),
        );
      },
    );
  }

  Widget _status(ThemeData theme, List<TrainBetween>? trains) {
    if (_loading) {
      return const Padding(padding: EdgeInsets.symmetric(vertical: 40), child: Center(child: CircularProgressIndicator()));
    }
    final text = _error ?? 'sf_no_trains'.tr();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 12),
      child: Column(
        children: [
          Icon(_error != null ? Icons.info_outline_rounded : Icons.train_outlined, size: 44, color: AppTheme.mutedColor(context)),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium),
          if (_error != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _find, child: Text('retry'.tr())),
          ],
        ],
      ),
    );
  }

  Widget _summary(ThemeData theme) {
    final muted = AppTheme.mutedColor(context);
    final trains = _trains;
    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      child: Row(
        children: [
          Icon(Icons.alt_route_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_name(_sFrom)}  →  ${_name(_sTo)}', style: theme.textTheme.titleMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(
                  [
                    '${L10n.weekdayShort(_sDate.weekday)}, ${L10n.dayMonth(_sDate)}',
                    if (trains != null) 'sf_trains_count'.tr(args: ['${trains.length}']),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          TextButton(onPressed: () => setState(() => _editing = true), child: Text('edit'.tr())),
        ],
      ),
    );
  }

  Widget _form(ThemeData theme) {
    final today = _today();
    final tomorrow = today.add(const Duration(days: 1));
    final isCustom = _date != today && _date != tomorrow;
    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerRight,
            children: [
              Column(
                children: [
                  StationField(
                    key: ValueKey('from$_rev'),
                    label: 'from_station'.tr(),
                    initialValue: _fromInitial,
                    onChanged: (v) {
                      _from = v;
                      _fromInitial = v;
                    },
                  ),
                  const SizedBox(height: 12),
                  StationField(
                    key: ValueKey('to$_rev'),
                    label: 'to_station'.tr(),
                    initialValue: _toInitial,
                    onChanged: (v) {
                      _to = v;
                      _toInitial = v;
                    },
                  ),
                ],
              ),
              Positioned(
                right: 44,
                child: Material(
                  color: theme.cardColor,
                  shape: const CircleBorder(),
                  elevation: 2,
                  child: IconButton(
                    icon: Icon(Icons.swap_vert_rounded, color: theme.colorScheme.primary),
                    onPressed: _swap,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('journey_date'.tr(), style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(label: Text('today'.tr()), selected: _date == today, onSelected: (_) => setState(() => _date = today)),
              ChoiceChip(label: Text('tomorrow'.tr()), selected: _date == tomorrow, onSelected: (_) => setState(() => _date = tomorrow)),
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
                  if (picked != null) setState(() => _date = DateTime(picked.year, picked.month, picked.day));
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _find,
              icon: const Icon(Icons.search_rounded),
              label: Text('sf_find_trains'.tr()),
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
          ),
        ],
      ),
    );
  }
}
