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
import 'run_days_strip.dart';

/// One train in the "search by route" results, laid out like a reservation site's
/// result row: name and number, departure -> arrival with duration, the days it
/// runs, distance and halts, then a tile per class showing fare and seat status.
///
/// Class tiles fill in lazily (the card asks the API only when it is built, and
/// only for the default class until the user taps another one).
class TrainFareCard extends StatefulWidget {
  final TrainBetween train;
  final DateTime date;

  /// Called with the class the user is looking at when they open the full details.
  final void Function(String? classCode, List<String> classes) onOpenDetails;

  const TrainFareCard({super.key, required this.train, required this.date, required this.onOpenDetails});

  @override
  State<TrainFareCard> createState() => _TrainFareCardState();
}

class _Tile {
  bool loading = false;
  bool unavailable = false;
  String? error;
  SeatDay? day;
  FareQuote? fare;
}

class _TrainFareCardState extends State<TrainFareCard> {
  static const _classOrder = ['3A', 'SL', 'CC', '2S', '2A', '1A', '3E', 'EC'];

  late final ReservationService _svc = ReservationService(context.read<ApiService>());
  List<String> _classes = const [];
  bool _classesLoading = true;
  String? _selected;
  final Map<String, _Tile> _tiles = {};
  final ScrollController _scroll = ScrollController();

  String get _lang => context.locale.languageCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadClasses());
  }

  Future<void> _loadClasses() async {
    try {
      final b = await _svc.basics(widget.train.number);
      if (!mounted) return;
      setState(() {
        _classes = b.classes;
        _classesLoading = false;
        _selected = b.classes.isEmpty
            ? null
            : _classOrder.firstWhere(b.classes.contains, orElse: () => b.classes.first);
      });
      if (_selected != null) {
        _loadTile(_selected!);
        // Bring the default class into view when the tiles are wider than the card.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scroll.hasClients) return;
          final idx = _classes.indexOf(_selected!);
          _scroll.jumpTo((idx * 120.0).clamp(0.0, _scroll.position.maxScrollExtent));
        });
      }
    } on ApiException {
      if (!mounted) return;
      setState(() => _classesLoading = false);
    }
  }

  Future<void> _loadTile(String cls) async {
    final tile = _tiles.putIfAbsent(cls, _Tile.new);
    if (tile.loading || tile.day != null || tile.unavailable) return;
    setState(() {
      tile.loading = true;
      tile.error = null;
    });
    final t = widget.train;
    try {
      final r = await Future.wait([
        _svc.seats(trainNo: t.number, from: t.fromCode, to: t.toCode, date: widget.date, classCode: cls),
        _svc.fare(trainNo: t.number, from: t.fromCode, to: t.toCode, date: widget.date, classCode: cls),
      ]);
      if (!mounted) return;
      setState(() {
        tile.day = seatDayFor(r[0] as SeatCalendar, widget.date);
        tile.fare = r[1] as FareQuote;
        tile.loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        tile.loading = false;
        if (e.isDataNotAvailable) {
          tile.unavailable = true;
        } else {
          tile.error = e.message;
        }
      });
    }
  }

  // --------------------------------------------------------------------- UI

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = widget.train;
    final lookup = StationLookupService.instance;
    final muted = AppTheme.mutedColor(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor(context)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(t.number,
                      style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    lookup.trainName(t.number, t.name, _lang),
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (t.type.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(t.type, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ),
          // ---- timeline
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _endpoint(theme, t.departure, t.fromCode, lookup.stationName(t.fromCode, t.fromName, _lang), CrossAxisAlignment.start)),
                SizedBox(
                  width: 92,
                  child: Column(
                    children: [
                      Text(t.durationMin > 0 ? L10n.duration(t.durationMin) : '',
                          style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.circle, size: 7, color: muted),
                          Expanded(child: Divider(color: muted.withValues(alpha: 0.5), height: 1, thickness: 1)),
                          Icon(Icons.train_rounded, size: 16, color: theme.colorScheme.primary),
                          Expanded(child: Divider(color: muted.withValues(alpha: 0.5), height: 1, thickness: 1)),
                          Icon(Icons.circle, size: 7, color: muted),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _endpoint(theme, t.arrival, t.toCode, lookup.stationName(t.toCode, t.toName, _lang), CrossAxisAlignment.end,
                      extraDays: t.extraDays),
                ),
              ],
            ),
          ),
          // ---- running days
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: RunDaysStrip(days: widget.train.boardingRunDays, highlight: widget.date.weekday),
          ),
          // ---- meta
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 16,
              runSpacing: 4,
              children: [
                if (t.distanceKm > 0) _meta(theme, Icons.straighten_rounded, 'distance_km'.tr(args: [t.distanceKm.toStringAsFixed(0)])),
                _meta(theme, Icons.pause_circle_outline_rounded, 'sf_halts'.tr(args: ['${t.halts}'])),
              ],
            ),
          ),
          const Padding(padding: EdgeInsets.fromLTRB(16, 12, 16, 0), child: Divider(height: 1)),
          // ---- classes
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 0),
            child: _classArea(theme),
          ),
        ],
      ),
    );
  }

  Widget _endpoint(ThemeData theme, String? time, String code, String name, CrossAxisAlignment align,
      {int extraDays = 0}) {
    final muted = AppTheme.mutedColor(context);
    return Column(
      crossAxisAlignment: align,
      children: [
        Text(time ?? '--:--', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        if (extraDays > 0)
          Text('sf_next_day'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.statusWaitlist, fontSize: 10)),
        const SizedBox(height: 2),
        Text(name,
            textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700)),
        Text(code, style: theme.textTheme.bodySmall?.copyWith(color: muted, fontSize: 11)),
      ],
    );
  }

  Widget _meta(ThemeData theme, IconData icon, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppTheme.mutedColor(context)),
          const SizedBox(width: 5),
          Text(text, style: theme.textTheme.bodySmall),
        ],
      );

  Widget _classArea(ThemeData theme) {
    if (_classesLoading) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 18),
        child: SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_classes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Text('sf_err_class'.tr(), style: theme.textTheme.bodySmall),
      );
    }
    final sel = _selected;
    final tile = sel == null ? null : _tiles[sel];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 96,
          child: ListView.separated(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _classes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) => _classTile(theme, _classes[i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: _selectedSummary(theme, sel, tile),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 8, bottom: 4),
            child: TextButton.icon(
              onPressed: () => widget.onOpenDetails(_selected, _classes),
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
              iconAlignment: IconAlignment.end,
              label: Text('sf_view_details'.tr()),
            ),
          ),
        ),
      ],
    );
  }

  Widget _classTile(ThemeData theme, String cls) {
    final tile = _tiles[cls];
    final selected = cls == _selected;
    final day = tile?.day;
    final color = tile == null || tile.unavailable
        ? AppTheme.mutedColor(context)
        : (day != null ? seatStatusColor(day) : AppTheme.mutedColor(context));
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        setState(() => _selected = cls);
        _loadTile(cls);
      },
      child: Container(
        width: 112,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: selected ? theme.colorScheme.primary.withValues(alpha: 0.10) : Colors.transparent,
          border: Border.all(
            color: selected ? theme.colorScheme.primary : AppTheme.borderColor(context),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                Text(cls, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const Spacer(),
                if (tile?.loading == true) const SizedBox(height: 12, width: 12, child: CircularProgressIndicator(strokeWidth: 2)),
              ],
            ),
            const SizedBox(height: 2),
            if (tile?.fare != null)
              Text('₹${formatInr(tile!.fare!.total)}', style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700))
            else
              Text(tile?.unavailable == true ? '—' : ' ', style: theme.textTheme.bodySmall),
            Text(
              day != null
                  ? seatStatusText(day)
                  : (tile?.unavailable == true ? 'st_not_available'.tr() : (tile?.loading == true ? '' : 'sf_tile_check'.tr())),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, height: 1.15, fontWeight: FontWeight.w800, color: color),
            ),
          ],
        ),
      ),
    );
  }

  Widget _selectedSummary(ThemeData theme, String? cls, _Tile? tile) {
    final muted = AppTheme.mutedColor(context);
    if (cls == null || tile == null || tile.loading) {
      return Text(cls == null ? '' : 'cls_$cls'.tr(), style: theme.textTheme.bodySmall?.copyWith(color: muted));
    }
    if (tile.unavailable) return Text('sf_err_class'.tr(), style: theme.textTheme.bodySmall);
    if (tile.error != null) return Text(tile.error!, style: theme.textTheme.bodySmall);
    final day = tile.day;
    final fare = tile.fare;
    if (day == null || fare == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$cls · ${'cls_$cls'.tr()}', style: theme.textTheme.bodySmall?.copyWith(color: muted)),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('₹${formatInr(fare.total)}',
                style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary, fontWeight: FontWeight.w800)),
            const SizedBox(width: 10),
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: seatStatusColor(day).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  seatStatusText(day),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: seatStatusColor(day)),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
