import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../widgets/premium_card.dart';
import 'seats_by_route_screen.dart';
import 'seats_by_train_screen.dart';

/// Single entry for seat availability + fare: first choose how to search.
class SeatsFareScreen extends StatelessWidget {
  const SeatsFareScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('seats_fare_title'.tr())),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _option(
              context,
              icon: Icons.alt_route_rounded,
              title: 'sf_by_route'.tr(),
              subtitle: 'sf_by_route_sub'.tr(),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SeatsByRouteScreen())),
            ),
            const SizedBox(height: 16),
            _option(
              context,
              icon: Icons.train_rounded,
              title: 'sf_by_train'.tr(),
              subtitle: 'sf_by_train_sub'.tr(),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SeatsByTrainScreen())),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(BuildContext context,
      {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    final theme = Theme.of(context);
    return PremiumCard(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.all(20),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: theme.colorScheme.primary, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.hintColor),
        ],
      ),
    );
  }
}
