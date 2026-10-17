import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/app_update_info.dart';
import 'api_service.dart';

class AppUpdateService {
  AppUpdateService._();
  static final instance = AppUpdateService._();

  /// Checks if an update is available on the remote server.
  /// Returns [AppUpdateInfo] if an update is available, or null if app is up to date or offline.
  Future<AppUpdateInfo?> checkForUpdate(ApiService apiService) async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      final currentVersion = packageInfo.version;

      final config = await apiService.getAppUpdateConfig();
      if (config == null) return null;

      final updateInfo = AppUpdateInfo.fromJson(config);
      final hasNewer = AppUpdateInfo.isNewer(updateInfo.latestVersion, currentVersion);

      if (!hasNewer) return null;

      final isForce = updateInfo.forceUpdate ||
          AppUpdateInfo.isBelowMin(updateInfo.minVersion, currentVersion);

      return AppUpdateInfo(
        latestVersion: updateInfo.latestVersion,
        minVersion: updateInfo.minVersion,
        forceUpdate: isForce,
        updateUrl: updateInfo.updateUrl,
        title: updateInfo.title,
        description: updateInfo.description,
        whatsNew: updateInfo.whatsNew,
      );
    } catch (e) {
      debugPrint('Update check error: $e');
      return null;
    }
  }

  /// Opens the Play Store page or update URL in external application
  Future<bool> launchStore(String url) async {
    try {
      final uri = Uri.parse(url);
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('Could not launch store url: $e');
      return false;
    }
  }
}
