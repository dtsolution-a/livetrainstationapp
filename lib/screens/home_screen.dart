import '../services/station_lookup_service.dart';
import 'package:flutter/material.dart';

import 'package:easy_localization/easy_localization.dart';
import '../utils/l10n.dart';
import 'package:provider/provider.dart';
import 'dart:async';

import '../models/user_profile.dart';
import '../providers/alarm_provider.dart';
import '../services/profile_service.dart';
import '../services/history_service.dart';
import '../services/lock_screen_service.dart';
import '../theme/app_theme.dart';
import '../widgets/active_alarm_card.dart';
import '../widgets/ad_placeholder.dart';
import '../widgets/location_disclosure_dialog.dart';
import '../widgets/premium_card.dart';
import '../widgets/station_swap_card.dart';
import '../widgets/voice_mic_button.dart';
import '../services/voice_search_service.dart';
import '../widgets/search_sheets.dart';


import '../widgets/station_field.dart';
import 'station_board_screen.dart';
import 'search_screen.dart';
import 'live_screen.dart';
import 'bookings_screen.dart';
import 'profile_screen.dart';
import '../widgets/language_picker.dart';
import 'seats_fare_screen.dart';
import 'blogs_screen.dart';
import '../widgets/blog_home_section.dart';

import '../providers/theme_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  String _boardStation = '';
  int _boardFieldKey = 0;
  final _profileService = ProfileService();
  final _historyService = HistoryService();
  UserProfile? _profile;
  bool _showOverLock = false;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    LockScreenService.instance.isEnabled().then((v) {
      if (mounted) setState(() => _showOverLock = v);
    });
  }

  Future<void> _toggleLockScreen(bool value) async {
    if (value) {
      final agreed = await LocationDisclosureDialog.showOverlayDisclosure(context);
      if (!agreed || !mounted) return;
    }
    final ok = await LockScreenService.instance.setEnabled(value);
    if (!mounted) return;
    setState(() => _showOverLock = ok ? value : false);
    if (value && !ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('overlay_permission_denied'.tr())),
      );
    }
  }

  Future<void> _loadProfile() async {
    final profile = await _profileService.loadProfile();
    if (mounted) setState(() => _profile = profile);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'greeting_night_owl'.tr();
    if (hour < 12) return 'greeting_morning'.tr();
    if (hour < 17) return 'greeting_afternoon'.tr();
    if (hour < 21) return 'greeting_evening'.tr();
    return 'greeting_night'.tr();
  }

  void _navigate(int index, {String? mode, String? query}) {
    Widget? targetScreen;
    if (index == 1) {
      targetScreen = SearchScreen(initialQuery: query, onNavigate: _navigate);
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

    final scaffold = Scaffold(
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
                        Expanded(
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    _greeting,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Consumer<ThemeProvider>(
                                  builder: (context, themeProvider, _) {
                                    return Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () {
                                            themeProvider.setTheme(isDark ? ThemeMode.light : ThemeMode.dark);
                                          },
                                          child: Icon(
                                            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                                            size: 20,
                                            color: theme.colorScheme.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 5),
                                        GestureDetector(
                                          onTap: () => showLanguageSheet(context),
                                          child: Image.asset(
                                            'assets/images/translate_icon.png',
                                            width: 30,
                                            height: 28,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              (profile != null && profile.name.isNotEmpty) ? L10n.displayName(profile.name) : 'traveller'.tr(),
                              style: theme.textTheme.displayMedium,
                            ),
                            const SizedBox(height: 10),
                            // Over-lock-screen toggle
                            Container(
                              padding: const EdgeInsets.only(left: 12, right: 2),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.screen_lock_portrait_rounded, size: 16, color: theme.colorScheme.primary),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'show_over_lock_screen'.tr(),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelMedium?.copyWith(
                                        color: theme.colorScheme.primary,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  Transform.scale(
                                    scale: 0.75,
                                    child: Switch(
                                      value: _showOverLock,
                                      onChanged: _toggleLockScreen,
                                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        ),
                        const SizedBox(width: 8),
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
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('please_enter_both_stations'.tr())));
                        }
                      },
                      onVoiceRoute: (from, to, date) {
                        final d = '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                        _navigate(1, mode: 'search', query: '$from|$to|$d');
                      },
                    ),
                    const SizedBox(height: 16),
                    _buildTrackAndCheckCard(context),
                    const SizedBox(height: 16),
                    _buildStationBoardCard(context),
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


              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Text('quick_access'.tr(), style: theme.textTheme.titleLarge),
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
                    _buildQuickCard(context, 'search_trains'.tr(), Icons.search_rounded, () => _navigate(1, mode: 'search')),
                    _buildQuickCard(context, 'live_train_status'.tr(), Icons.online_prediction_rounded, () => _navigate(2, mode: 'train')),
                    _buildQuickCard(context, 'pnr_status'.tr(), Icons.credit_card_rounded, () => _navigate(3)),
                    _buildQuickCard(context, 'settings'.tr(), Icons.person_rounded, () => _navigate(4)),
                    _buildQuickCard(context, 'seats_fare_title'.tr(), Icons.event_seat_rounded, _openSeatsFare),
                    _buildQuickCard(context, 'blogs_title'.tr(), Icons.menu_book_rounded, _openBlogs),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              _buildRecentHistorySection(context, theme),

              const SizedBox(height: 16),

              const BlogHomeSection(),
            ],
          ),
        ),
      ),
      ),
      bottomNavigationBar: Container(
        color: theme.scaffoldBackgroundColor,
        child: const SafeArea(
          child: AdPlaceholder(type: AdType.banner, height: 60),
        ),
      ),
    );

    return scaffold;
  }


  void _openBlogs() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BlogsScreen()));
  }

  void _openSeatsFare() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SeatsFareScreen()));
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

  int _historyTabIndex = 0;

  Widget _buildRecentHistorySection(BuildContext context, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Text('recent_history'.tr(), style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildHistoryTab(0, 'tab_live_trains'.tr(), Icons.train_rounded, theme),
                const SizedBox(width: 8),
                _buildHistoryTab(1, 'tab_pnr'.tr(), Icons.credit_card_rounded, theme),
                const SizedBox(width: 8),
                _buildHistoryTab(2, 'tab_routes'.tr(), Icons.route_rounded, theme),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: _buildHistoryContent(theme),
        ),
      ],
    );
  }

  Widget _buildHistoryTab(int index, String label, IconData icon, ThemeData theme) {
    bool isSelected = _historyTabIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _historyTabIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : theme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? theme.colorScheme.primary : theme.dividerColor),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.white : theme.iconTheme.color),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.white : theme.textTheme.bodyMedium?.color,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryContent(ThemeData theme) {
    if (_historyTabIndex == 0) {
      final trains = _historyService.trainHistory;
      if (trains.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('no_live_train_history'.tr())));
      return Column(
        children: trains.take(5).map((t) {
          final parts = t.split('|');
          final tNo = parts[0];
          final tName = StationLookupService.instance.trainName(tNo, parts.length > 1 ? parts[1] : '', context.locale.languageCode);
          return PremiumCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            onTap: () => _navigate(2, mode: 'train', query: tNo),
            child: Row(
              children: [
                Icon(Icons.train_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tNo, style: const TextStyle(fontWeight: FontWeight.bold)),
                      if (tName.isNotEmpty) Text(tName, style: TextStyle(fontSize: 12, color: theme.hintColor)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
              ],
            ),
          );
        }).toList(),
      );
    } else if (_historyTabIndex == 1) {
      final pnrs = _historyService.pnrHistory;
      if (pnrs.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('no_pnr_search_history'.tr())));
      return Column(
        children: pnrs.take(5).map((pnr) => PremiumCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(12),
          onTap: () => _navigate(3, query: pnr),
          child: Row(
            children: [
              Icon(Icons.credit_card_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 16),
              Expanded(child: Text(pnr, style: const TextStyle(fontWeight: FontWeight.bold))),
              const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
            ],
          ),
        )).toList(),
      );
    } else {
      final routes = _historyService.routeHistory;
      if (routes.isEmpty) return Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('no_route_search_history'.tr())));
      return Column(
        children: routes.take(5).map((r) {
          final parts = r.split('|');
          final from = parts[0];
          final to = parts.length > 1 ? parts[1] : '';
          return PremiumCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            onTap: () => _navigate(1, mode: 'search', query: r),
            child: Row(
              children: [
                Icon(Icons.route_rounded, color: theme.colorScheme.primary),
                const SizedBox(width: 16),
                Expanded(child: Text('$from  →  $to', style: const TextStyle(fontWeight: FontWeight.bold))),
                const Icon(Icons.chevron_right_rounded, size: 20, color: Colors.grey),
              ],
            ),
          );
        }).toList(),
      );
    }
  }

  void _openStationBoard() {
    final code = _boardStation.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('board_pick_station'.tr())));
      return;
    }
    FocusScope.of(context).unfocus();
    Navigator.push(context, MaterialPageRoute(builder: (_) => StationBoardScreen(initialCode: code)));
  }

  Widget _buildStationBoardCard(BuildContext context) {
    final theme = Theme.of(context);
    return PremiumCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.departure_board_rounded, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'station_board_title'.tr(),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StationField(
                  key: ValueKey('board_$_boardFieldKey'),
                  label: 'search_station'.tr(),
                  hint: 'enter_station_name'.tr(),
                  onChanged: (v) => _boardStation = v,
                ),
              ),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: _openStationBoard,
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

  Widget _buildTrackAndCheckCard(BuildContext context) {
    final theme = Theme.of(context);
    return PremiumCard(
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'track_train_or_pnr'.tr(),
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
                    hintText: 'enter_train_number'.tr(),
                    hintStyle: theme.textTheme.bodyMedium?.copyWith(color: theme.hintColor),
                    prefixIcon: Icon(Icons.search_rounded, color: theme.colorScheme.primary),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0), // Use 0 vertical since decoration handles it
                    suffixIcon: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _searchController,
                      builder: (context, value, _) {
                        if (value.text.isNotEmpty) return const SizedBox.shrink();
                        return VoiceMicButton(onText: (t) {
                          // Say a 5-digit train number or a 10-digit PNR.
                          final d = VoiceSearchService.digitsOnly(t);
                          if (d.isEmpty) return;
                          _searchController.text = d;
                          if (d.length == 5 || d.length == 10) _handleQuickJump();
                        });
                      },
                    ),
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
