import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import '../utils/l10n.dart';
import 'dart:io';

import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../services/history_service.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_card.dart';
import '../providers/theme_provider.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileService = ProfileService();
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final profile = await _profileService.loadProfile();
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _editProfile() async {
    final result = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(builder: (_) => EditProfileScreen(initial: _profile ?? UserProfile.empty)),
    );
    if (result != null && mounted) setState(() => _profile = result);
  }

  Future<void> _confirmAndClear(String title, String message, Future<void> Function() action) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text('cancel'.tr())),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('clear'.tr(), style: const TextStyle(color: AppTheme.statusCancelled)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('cleared_snack'.tr(args: [title]))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = AppTheme.mutedColor(context);
    final historyService = context.read<HistoryService>();
    final profile = _profile;

    return Scaffold(
      appBar: AppBar(title: Text('profile'.tr()), centerTitle: false),
      body: profile == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  PremiumCard(
                    padding: const EdgeInsets.all(24),
                    margin: EdgeInsets.zero,
                    child: Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          alignment: Alignment.center,
                          child: (profile.photoPath != null)
                              ? ClipOval(
                                  child: Image.file(
                                    File(profile.photoPath!),
                                    width: 72,
                                    height: 72,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Text(
                                  profile.initials,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 28),
                                ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(profile.name.isEmpty ? 'add_your_name'.tr() : L10n.displayName(profile.name),
                                  style: theme.textTheme.headlineMedium),
                              const SizedBox(height: 4),
                              if (profile.email.isNotEmpty)
                                Text(profile.email, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                              if (profile.phone.isNotEmpty)
                                Text(profile.phone, style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
                            ],
                          ),
                        ),
                        Container(
                          decoration: BoxDecoration(
                            color: theme.colorScheme.tertiary.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            icon: Icon(Icons.edit_rounded, color: theme.colorScheme.primary),
                            onPressed: _editProfile,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text('appearance'.tr(), style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  // ── Theme Card ──
                  PremiumCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.zero,
                    child: Consumer<ThemeProvider>(
                      builder: (ctx, themeProvider, _) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.dark_mode_rounded, color: theme.colorScheme.onSurface, size: 20),
                              ),
                              const SizedBox(width: 16),
                              Expanded(child: Text('theme_label'.tr(), style: theme.textTheme.titleMedium)),
                              DropdownButtonHideUnderline(
                                child: DropdownButton<ThemeMode>(
                                  value: themeProvider.themeMode,
                                  items: [
                                    DropdownMenuItem(value: ThemeMode.system, child: Text('theme_system'.tr())),
                                    DropdownMenuItem(value: ThemeMode.light, child: Text('theme_light'.tr())),
                                    DropdownMenuItem(value: ThemeMode.dark, child: Text('theme_dark'.tr())),
                                  ],
                                  onChanged: (mode) {
                                    if (mode != null) themeProvider.setTheme(mode);
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  // ── Language Card ──
                  PremiumCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: EdgeInsets.zero,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Image.asset(
                              'assets/images/translate_icon.png',
                              width: 20,
                              height: 20,
                              fit: BoxFit.contain,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('language_label'.tr(), style: theme.textTheme.titleMedium),
                                Text(
                                  context.locale.languageCode == 'hi' ? 'हिंदी' : 'English',
                                  style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedColor(context)),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              final newLocale = context.locale.languageCode == 'en'
                                  ? const Locale('hi') : const Locale('en');
                              context.setLocale(newLocale);
                              setState(() {});
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: 56,
                              height: 30,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                color: context.locale.languageCode == 'hi'
                                    ? theme.colorScheme.primary
                                    : Colors.grey.shade300,
                              ),
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Positioned(
                                    left: context.locale.languageCode == 'hi' ? 8 : null,
                                    right: context.locale.languageCode == 'hi' ? null : 8,
                                    child: Text(
                                      context.locale.languageCode == 'hi' ? 'अ' : 'A',
                                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  AnimatedAlign(
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeInOut,
                                    alignment: context.locale.languageCode == 'hi'
                                        ? Alignment.centerRight : Alignment.centerLeft,
                                    child: Padding(
                                      padding: const EdgeInsets.all(3),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text('history'.tr(), style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  _settingsTile(
                    context,
                    icon: Icons.confirmation_number_rounded,
                    label: 'clear_pnr_history'.tr(),
                    onTap: () => _confirmAndClear('pnr_history_title'.tr(), 'clear_pnr_msg'.tr(), () async {
                      for (final pnr in List<String>.from(historyService.pnrHistory)) {
                        await historyService.removePnr(pnr);
                      }
                    }),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.train_rounded,
                    label: 'clear_train_history'.tr(),
                    onTap: () => _confirmAndClear('train_history_title'.tr(), 'clear_train_msg'.tr(), () async {
                      for (final train in List<String>.from(historyService.trainHistory)) {
                        await historyService.removeTrain(train);
                      }
                    }),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.business_rounded,
                    label: 'clear_station_history'.tr(),
                    onTap: () => _confirmAndClear('station_history_title'.tr(), 'clear_station_msg'.tr(), () async {
                      for (final station in List<String>.from(historyService.stationHistory)) {
                        await historyService.removeStation(station);
                      }
                    }),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.delete_sweep_rounded,
                    label: 'clear_all_history'.tr(),
                    danger: true,
                    onTap: () => _confirmAndClear('all_history_title'.tr(), 'clear_all_msg'.tr(), () async {
                      await historyService.clearAll();
                    }),
                  ),
                  const SizedBox(height: 32),
                  Text('about'.tr(), style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  _settingsTile(
                    context,
                    icon: Icons.info_outline_rounded,
                    label: 'about_app'.tr(),
                    onTap: () => _showAboutAppDialog(context),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.privacy_tip_outlined,
                    label: 'privacy_policy'.tr(),
                    onTap: _openPrivacyPolicy,
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.verified_outlined,
                    label: 'app_version'.tr(),
                    trailingText: '1.0.0',
                    onTap: null,
                  ),
                ],
              ),
            ),
    );
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(
      'https://sites.google.com/view/livetrainstation/home?pli=1&authuser=0',
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  void _showAboutAppDialog(BuildContext context) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/app_icon.png',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'app_title'.tr(),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${'app_version'.tr()}: 1.0.0',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppTheme.mutedColor(context),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Text(
          'about_app_desc'.tr(),
          style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openPrivacyPolicy();
            },
            child: Text('privacy_policy'.tr()),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text('done'.tr()),
          ),
        ],
      ),
    );
  }

  Widget _settingsTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    String? trailingText,
    bool danger = false,
  }) {
    final theme = Theme.of(context);
    final color = danger ? AppTheme.statusCancelled : theme.colorScheme.onSurface;

    return PremiumCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(label, style: theme.textTheme.titleMedium?.copyWith(color: color)),
        trailing: trailingText != null
            ? Text(
                trailingText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppTheme.mutedColor(context),
                  fontWeight: FontWeight.w600,
                ),
              )
            : (onTap != null
                ? Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.mutedColor(context))
                : null),
      ),
    );
  }
}
