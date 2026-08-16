import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../models/user_profile.dart';
import '../providers/alarm_provider.dart';
import '../services/profile_service.dart';
import '../theme/app_theme.dart';
import '../widgets/active_alarm_card.dart';
import '../widgets/ad_placeholder.dart';
import '../widgets/premium_card.dart';
import '../widgets/station_swap_card.dart';
import '../widgets/search_sheets.dart';

import 'search_screen.dart';
import 'live_screen.dart';
import 'bookings_screen.dart';
import 'profile_screen.dart';
import '../providers/theme_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  final _profileService = ProfileService();
  UserProfile? _profile;
  
  int _bannerIndex = 0;
  final List<String> _bannerTexts = ['Your Smart\nCompanion', 'Live Train\nTracking', 'Instant PNR\nStatus', 'Seat\nAvailability'];
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (mounted) setState(() => _bannerIndex = (_bannerIndex + 1) % _bannerTexts.length);
    });
  }

  Future<void> _loadProfile() async {
    final profile = await _profileService.loadProfile();
    if (mounted) setState(() => _profile = profile);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _bannerTimer?.cancel();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'Up late? Night owl 🦉';
    if (hour < 12) return 'Rise & Shine 🌅';
    if (hour < 17) return 'Good Afternoon ☕';
    if (hour < 21) return 'Good Evening 🌇';
    return 'Good Night 🌙';
  }

  void _navigate(int index, {String? mode, String? query}) {
    Widget? targetScreen;
    if (index == 1) {
      targetScreen = SearchScreen(initialQuery: query);
    } else if (index == 2) {
      targetScreen = LiveScreen(initialMode: mode, initialQuery: query);
    } else if (index == 3) {
      targetScreen = BookingsScreen(initialPnr: query);
    } else if (index == 4) {
      targetScreen = const ProfileScreen();
    }

    if (targetScreen != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => targetScreen!));
    }
  }

  void _handleQuickJump() {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();

    if (RegExp(r'^\d{10}$').hasMatch(query)) {
      _navigate(3, query: query); 
    } else {
      _navigate(2, mode: 'train', query: query); 
    }
    _searchController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profile = _profile;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Premium Header
              Container(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), // Reduced top and bottom padding
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [theme.colorScheme.surface, theme.colorScheme.surface]
                        : [AppTheme.mint.withValues(alpha: 0.3), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _greeting,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Consumer<ThemeProvider>(
                                  builder: (context, themeProvider, _) {
                                    return GestureDetector(
                                      onTap: () {
                                        themeProvider.setTheme(isDark ? ThemeMode.light : ThemeMode.dark);
                                      },
                                      child: Icon(
                                        isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                        size: 20,
                                        color: theme.colorScheme.primary,
                                      ),
                                    );
                                  }
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (profile != null && profile.name.isNotEmpty) ? profile.name : 'Traveller',
                              style: theme.textTheme.displayMedium,
                            ),
                            const SizedBox(height: 10),
                            // Small Pill Button
                            GestureDetector(
                              onTap: () => _navigate(2, mode: 'train'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary, // Darker color
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Live Train Tracking',
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: isDark ? AppTheme.darkBackground : Colors.white,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_outward_rounded,
                                      color: isDark ? AppTheme.darkBackground : Colors.white,
                                      size: 14,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => _navigate(4),
                          child: Image.asset(
                            'assets/images/asw.png',
                            height: 135,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                profile?.initials ?? '?',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),

                    // From / To Card
                    StationSwapCard(
                      onSearch: (from, to) {
                        if (from.isNotEmpty && to.isNotEmpty) {
                          _navigate(1, mode: 'search', query: '$from|$to');
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter both stations')));
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildTrackAndCheckCard(context),
                  ],
                ),
              ),

              Consumer<AlarmProvider>(
                builder: (context, alarm, _) {
                  if (!alarm.isActive) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                    child: ActiveAlarmCard(
                      alarm: alarm,
                      onTap: () => _navigate(2, mode: 'train', query: alarm.trainNo),
                    ),
                  );
                },
              ),

              const SizedBox(height: 10), // Added to prevent banner from touching the card above it

              // Service Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Base Card (Invisible text holds the exact height needed)
                    PremiumCard(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.all(24),
                      backgroundColor: theme.colorScheme.primary,
                      child: SizedBox(
                        width: double.infinity, // Force full width!
                        child: Visibility(
                          maintainSize: true,
                          maintainAnimation: true,
                          maintainState: true,
                          visible: false,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('INDIAN RAILWAYS', style: theme.textTheme.labelLarge),
                              const SizedBox(height: 8),
                              Text('Live Train\nTracking', style: theme.textTheme.headlineMedium?.copyWith(height: 1.2)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    
                    // 2. The Doodle
                    Positioned(
                      right: -10,
                      bottom: -10, // Pops out slightly from the bottom
                      top: -30,    // Pops out massively from the top
                      left: 30,    // Don't bleed out of the left screen edge
                      child: Image.asset(
                        'assets/images/doodle.png',
                        fit: BoxFit.contain,
                        alignment: Alignment.centerRight,
                        errorBuilder: (context, error, stackTrace) => const SizedBox(),
                      ),
                    ),

                    // 2.5 Gradient Overlay (Fades left-to-right to keep text readable)
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: [
                                theme.colorScheme.primary, // 100% solid on the left
                                theme.colorScheme.primary.withValues(alpha: 0.85),
                                theme.colorScheme.primary.withValues(alpha: 0.0), // 100% transparent on the right
                              ],
                              stops: const [0.0, 0.4, 0.9],
                            ),
                          ),
                        ),
                      ),
                    ),

                    // 3. The Text (Rendered on top of the doodle so it remains readable)
                    Positioned(
                      left: 24,
                      top: 24,
                      right: 120, // Prevents text from drawing over the character on the right
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'INDIAN RAILWAYS',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: isDark ? AppTheme.darkBackground.withValues(alpha: 0.7) : Colors.white70,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (Widget child, Animation<double> animation) {
                              return FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween<Offset>(begin: const Offset(0.0, 0.2), end: Offset.zero).animate(animation),
                                  child: child,
                                ),
                              );
                            },
                            child: Text(
                              _bannerTexts[_bannerIndex],
                              key: ValueKey<int>(_bannerIndex),
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: isDark ? AppTheme.darkBackground : Colors.white,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const AdPlaceholder(type: AdType.native, height: 120),

              const SizedBox(height: 24),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Text('Quick Access', style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.85,
                  children: [
                    _buildQuickCard(context, 'Search', Icons.search_rounded, () => _navigate(1, mode: 'search')),
                    _buildQuickCard(context, 'Live Train', Icons.online_prediction_rounded, () => _navigate(2, mode: 'train')),
                    _buildQuickCard(context, 'PNR Status', Icons.credit_card_rounded, () => _navigate(3)),
                    _buildQuickCard(context, 'Seat Avail', Icons.event_seat_rounded, () => showAvailabilitySheet(context)),
                    _buildQuickCard(context, 'Fare Info', Icons.payments_rounded, () => showFareSheet(context)),
                    _buildQuickCard(context, 'History', Icons.history_rounded, () => _navigate(2, mode: 'history')),
                    _buildQuickCard(context, 'About', Icons.info_outline_rounded, () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('RaiilSaathi v1.0')))),
                    _buildQuickCard(context, 'Profile', Icons.person_rounded, () => _navigate(4)),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Popular Routes', style: theme.textTheme.titleLarge),
                    GestureDetector(
                      onTap: () => _navigate(1, mode: 'search'),
                      child: Text(
                        'See all',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  children: [
                    _buildRouteCard(context, 'Delhi', 'NDLS', 'Mumbai', 'MMCT', () => _navigate(1, mode: 'search', query: 'NDLS|MMCT')),
                    _buildRouteCard(context, 'Ahmedabad', 'ADI', 'Jaipur', 'JP', () => _navigate(1, mode: 'search', query: 'ADI|JP')),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ));
  }

  Widget _buildQuickCard(BuildContext context, String label, IconData icon, VoidCallback onTap) {
    final theme = Theme.of(context);
    return PremiumCard(
      padding: EdgeInsets.zero,
      margin: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: theme.colorScheme.primary, size: 24),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }

  Widget _buildRouteCard(BuildContext context, String from, String fromCode, String to, String toCode, VoidCallback onTap) {
    final theme = Theme.of(context);
    return PremiumCard(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(from, style: theme.textTheme.titleMedium),
                Text(fromCode, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontSize: 12)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiary.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.swap_horiz_rounded, color: theme.colorScheme.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(to, style: theme.textTheme.titleMedium),
                Text(toCode, style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackAndCheckCard(BuildContext context) {
    final theme = Theme.of(context);
    return PremiumCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Track Train or PNR Status',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Enter 5-digit Train No. or 10-digit PNR',
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
                    prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0), // Use 0 vertical since decoration handles it
                  ),
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _handleQuickJump(),
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _handleQuickJump,
                child: Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.primary.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
