import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/alarm_provider.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'live_screen.dart';
import 'bookings_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  String? _searchMode;
  String? _liveMode;
  String? _pendingQuery;
  int _navRequestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The background service can clear an alarm (reached/triggered) while
    // the app is backgrounded; re-sync so the UI doesn't show a stale
    // "active" state when the user comes back.
    if (state == AppLifecycleState.resumed) {
      context.read<AlarmProvider>().refresh();
    }
  }

  /// Called by HomeScreen's quick-access grid / search bar to jump to a
  /// specific tab, optionally opening it on a specific sub-tab (e.g. Live
  /// screen's "history" tab instead of its default "live train" tab) with
  /// an optional prefilled query (PNR / train no / station code / "from|to").
  void _navigate(int index, {String? mode, String? query}) {
    setState(() {
      _currentIndex = index;
      if (index == 1) _searchMode = mode;
      if (index == 2) _liveMode = mode;
      _pendingQuery = query;
      _navRequestId++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onNavigate: _navigate),
      SearchScreen(
        key: ValueKey('search-$_navRequestId'),
        initialQuery: _currentIndex == 1 ? _pendingQuery : null,
        onNavigate: _navigate,
      ),
      LiveScreen(
        key: ValueKey('live-$_navRequestId'),
        initialMode: _liveMode,
        initialQuery: _currentIndex == 2 ? _pendingQuery : null,
      ),
      BookingsScreen(
        key: ValueKey('bookings-$_navRequestId'),
        initialPnr: _currentIndex == 3 ? _pendingQuery : null,
      ),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.deepTeal,
        unselectedItemColor: Colors.grey.shade500,
        showSelectedLabels: true,
        showUnselectedLabels: true,
        selectedFontSize: 12,
        unselectedFontSize: 12,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.search_rounded),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Consumer<AlarmProvider>(
              builder: (context, alarm, child) => Badge(
                isLabelVisible: alarm.isActive,
                smallSize: 8,
                child: child,
              ),
              child: const Icon(Icons.radar_rounded),
            ),
            label: 'Live',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.confirmation_number_rounded),
            label: 'Bookings',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
