import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear', style: TextStyle(color: AppTheme.statusCancelled)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await action();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$title cleared')));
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
      appBar: AppBar(title: const Text('Profile'), centerTitle: false),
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
                              Text(profile.name.isEmpty ? 'Add your name' : profile.name,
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
                  Text('Appearance', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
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
                              Expanded(
                                child: Text('Theme', style: theme.textTheme.titleMedium),
                              ),
                              DropdownButtonHideUnderline(
                                child: DropdownButton<ThemeMode>(
                                  value: themeProvider.themeMode,
                                  items: const [
                                    DropdownMenuItem(value: ThemeMode.system, child: Text('System')),
                                    DropdownMenuItem(value: ThemeMode.light, child: Text('Light')),
                                    DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark')),
                                  ],
                                  onChanged: (mode) {
                                    if (mode != null) {
                                      themeProvider.setTheme(mode);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text('History', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  _settingsTile(
                    context,
                    icon: Icons.confirmation_number_rounded,
                    label: 'Clear PNR history',
                    onTap: () => _confirmAndClear('PNR history', 'This removes all saved PNR searches.', () async {
                      for (final pnr in List<String>.from(historyService.pnrHistory)) {
                        await historyService.removePnr(pnr);
                      }
                    }),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.train_rounded,
                    label: 'Clear train history',
                    onTap: () => _confirmAndClear('Train history', 'This removes all saved train lookups.', () async {
                      for (final train in List<String>.from(historyService.trainHistory)) {
                        await historyService.removeTrain(train);
                      }
                    }),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.business_rounded,
                    label: 'Clear station history',
                    onTap: () => _confirmAndClear('Station history', 'This removes all saved station lookups.', () async {
                      for (final station in List<String>.from(historyService.stationHistory)) {
                        await historyService.removeStation(station);
                      }
                    }),
                  ),
                  _settingsTile(
                    context,
                    icon: Icons.delete_sweep_rounded,
                    label: 'Clear all history',
                    danger: true,
                    onTap: () => _confirmAndClear('All history', 'This removes every saved PNR, train and station lookup.', () async {
                      await historyService.clearAll();
                    }),
                  ),
                  const SizedBox(height: 32),
                  Text('About', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 16),
                  _settingsTile(context, icon: Icons.info_outline_rounded, label: 'RaiilSaathi v1.0.0', onTap: null),
                ],
              ),
            ),
    );
  }

  Widget _settingsTile(BuildContext context, {required IconData icon, required String label, VoidCallback? onTap, bool danger = false}) {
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
        trailing: onTap != null ? Icon(Icons.chevron_right_rounded, size: 20, color: AppTheme.mutedColor(context)) : null,
      ),
    );
  }
}
