import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../utils/l10n.dart';
import '../widgets/premium_card.dart';
import '../widgets/station_field.dart';
import 'route_trains_screen.dart';

/// Search by route: From, To, date. The next screen lists every train that runs
/// between them on that date.
class SeatsByRouteScreen extends StatefulWidget {
  const SeatsByRouteScreen({super.key});

  @override
  State<SeatsByRouteScreen> createState() => _SeatsByRouteScreenState();
}

class _SeatsByRouteScreenState extends State<SeatsByRouteScreen> {
  String _from = '';
  String _to = '';
  String _fromInitial = '';
  String _toInitial = '';
  int _rev = 0; // bumped when swapping so the two fields rebuild with new text
  DateTime _date = _today();

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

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

  void _find() {
    if (_from.length < 2 || _to.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('please_enter_both_stations'.tr())));
      return;
    }
    if (_from == _to) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('sf_same_station'.tr())));
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => RouteTrainsScreen(from: _from, to: _to, date: _date)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = _today();
    final tomorrow = today.add(const Duration(days: 1));
    final isCustom = _date != today && _date != tomorrow;
    return Scaffold(
      appBar: AppBar(title: Text('sf_by_route'.tr())),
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
                  const SizedBox(height: 18),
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
                  const SizedBox(height: 20),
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
            ),
          ],
        ),
      ),
    );
  }
}
