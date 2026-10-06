import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'premium_card.dart';
import 'premium_button.dart';
import 'station_field.dart';

class StationSwapCard extends StatefulWidget {
  final String initialFrom;
  final String initialTo;
  final void Function(String from, String to) onSearch;

  const StationSwapCard({
    super.key,
    this.initialFrom = '',
    this.initialTo = '',
    required this.onSearch,
  });

  @override
  State<StationSwapCard> createState() => _StationSwapCardState();
}

class _StationSwapCardState extends State<StationSwapCard> {
  late String _from;
  late String _to;
  int _swapCounter = 0;

  @override
  void initState() {
    super.initState();
    _from = widget.initialFrom;
    _to = widget.initialTo;
  }

  void _swap() {
    setState(() {
      final temp = _from;
      _from = _to;
      _to = temp;
      _swapCounter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Column(
                children: [
                  StationField(
                    label: 'from_station'.tr(),
                    hint: 'eg_ndls'.tr(),
                    initialValue: _from,
                    onChanged: (v) => _from = v,
                    key: ValueKey('from_$_swapCounter'),
                  ),
                  const SizedBox(height: 12),
                  StationField(
                    label: 'to_station'.tr(),
                    hint: 'eg_mmct'.tr(),
                    initialValue: _to,
                    onChanged: (v) => _to = v,
                    key: ValueKey('to_$_swapCounter'),
                  ),
                ],
              ),
              // Overlapping Swap Button on the right
              Positioned(
                right: 24,
                child: GestureDetector(
                  onTap: _swap,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor, // Solid background so it hides the input borders underneath
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                      border: Border.all(
                        color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Icons.swap_vert_rounded,
                      color: Theme.of(context).colorScheme.primary,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          // Revamped Gradient Search Button
          GestureDetector(
            onTap: () => widget.onSearch(_from, _to),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [
                    Theme.of(context).colorScheme.primary,
                    Theme.of(context).colorScheme.secondary,
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.directions_transit_rounded, color: Colors.white, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    'search_trains'.tr(),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      fontSize: 16,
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
}
