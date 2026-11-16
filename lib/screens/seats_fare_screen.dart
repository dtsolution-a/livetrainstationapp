import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../widgets/seats_route_panel.dart';
import '../widgets/seats_train_panel.dart';

/// Seat availability and fare in one screen. The two ways to search sit in a tab
/// bar at the top; only the chosen one is shown, and its results appear under it.
class SeatsFareScreen extends StatefulWidget {
  const SeatsFareScreen({super.key});

  @override
  State<SeatsFareScreen> createState() => _SeatsFareScreenState();
}

class _SeatsFareScreenState extends State<SeatsFareScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('seats_fare_title'.tr()),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(icon: const Icon(Icons.alt_route_rounded), text: 'sf_tab_route'.tr()),
            Tab(icon: const Icon(Icons.train_rounded), text: 'sf_tab_train'.tr()),
          ],
        ),
      ),
      body: SafeArea(
        child: TabBarView(
          controller: _tabs,
          // Tapping a tab switches; swiping is off because the class tiles inside the
          // cards scroll sideways and the two gestures would fight.
          physics: const NeverScrollableScrollPhysics(),
          children: const [SeatsRoutePanel(), SeatsTrainPanel()],
        ),
      ),
    );
  }
}
