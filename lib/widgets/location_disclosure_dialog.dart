import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';

class LocationDisclosureDialog extends StatelessWidget {
  final bool isOverlayMode;

  const LocationDisclosureDialog({
    super.key,
    this.isOverlayMode = false,
  });

  /// Shows the prominent disclosure dialog for Lock Screen / Display over other apps.
  static Future<bool> showOverlayDisclosure(BuildContext context) async {
    if (!context.mounted) return false;
    final agreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LocationDisclosureDialog(isOverlayMode: true),
    );
    return agreed == true;
  }

  /// Shows the prominent disclosure dialog for Location and returns true if the user agrees.
  static Future<bool> showDisclosure(BuildContext context) async {
    if (!context.mounted) return false;
    final agreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LocationDisclosureDialog(isOverlayMode: false),
    );
    return agreed == true;
  }

  /// Shows the Google Play compliant prominent disclosure dialog for Location.
  /// If the user taps "Agree & Continue", requests runtime location permission
  /// and returns true if granted.
  /// If the user taps "Not Now", returns false without showing the system dialog.
  static Future<bool> requestWithDisclosure(BuildContext context) async {
    // 1. If already granted, no need to ask or disclose again
    if (await Permission.location.isGranted) {
      return true;
    }

    // 2. Show prominent disclosure dialog
    final agreed = await showDisclosure(context);
    if (!agreed) return false;

    // 3. User consented; now trigger the OS runtime permission
    final status = await Permission.location.request();
    return status.isGranted;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 16,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(22.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Icon & Title
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.mint.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOverlayMode
                          ? Icons.screen_lock_portrait_rounded
                          : Icons.location_on_rounded,
                      color: AppTheme.mint,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      (isOverlayMode
                              ? 'overlay_disclosure_title'
                              : 'loc_disclosure_title')
                          .tr(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Text(
                (isOverlayMode
                        ? 'overlay_disclosure_desc'
                        : 'loc_disclosure_desc')
                    .tr(),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),

              // Feature items
              if (isOverlayMode) ...[
                _buildFeatureItem(
                  context,
                  Icons.train_rounded,
                  'overlay_disclosure_feat_1'.tr(),
                ),
                const SizedBox(height: 10),
                _buildFeatureItem(
                  context,
                  Icons.alarm_on_rounded,
                  'overlay_disclosure_feat_2'.tr(),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.deepTeal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.deepTeal.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.settings_suggest_rounded,
                        size: 18,
                        color: AppTheme.deepTeal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'overlay_disclosure_instruction'.tr(),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.9),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                _buildFeatureItem(
                  context,
                  Icons.speed_rounded,
                  'loc_disclosure_feat_1'.tr(),
                ),
                const SizedBox(height: 10),
                _buildFeatureItem(
                  context,
                  Icons.alt_route_rounded,
                  'loc_disclosure_feat_2'.tr(),
                ),
                const SizedBox(height: 10),
                _buildFeatureItem(
                  context,
                  Icons.alarm_on_rounded,
                  'loc_disclosure_feat_3'.tr(),
                ),
              ],
              const SizedBox(height: 16),

              // Privacy Notice Box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? Colors.black26 : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.08),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.privacy_tip_outlined,
                      size: 18,
                      color: AppTheme.mint,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        (isOverlayMode
                                ? 'overlay_disclosure_privacy'
                                : 'loc_disclosure_privacy')
                            .tr(),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        'loc_disclosure_deny'.tr(),
                        style: TextStyle(
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.deepTeal,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'loc_disclosure_agree'.tr(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.mint),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              height: 1.35,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.85),
            ),
          ),
        ),
      ],
    );
  }
}
