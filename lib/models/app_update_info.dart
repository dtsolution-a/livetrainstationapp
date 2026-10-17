class AppUpdateInfo {
  final String latestVersion;
  final String minVersion;
  final bool forceUpdate;
  final String updateUrl;
  final String? title;
  final String? description;
  final List<String> whatsNew;

  const AppUpdateInfo({
    required this.latestVersion,
    this.minVersion = '1.0.0',
    this.forceUpdate = false,
    this.updateUrl = 'https://play.google.com/store/apps/details?id=com.livetrainstation.raiilsaathi',
    this.title,
    this.description,
    this.whatsNew = const [],
  });

  factory AppUpdateInfo.fromJson(Map<String, dynamic> json) {
    List<String> list = [];
    if (json['whats_new'] is List) {
      list = (json['whats_new'] as List).map((e) => e.toString()).toList();
    } else if (json['whats_new'] is String) {
      list = (json['whats_new'] as String)
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }

    return AppUpdateInfo(
      latestVersion: json['latest_version']?.toString() ?? '1.0.0',
      minVersion: json['min_version']?.toString() ?? '1.0.0',
      forceUpdate: json['force_update'] == true,
      updateUrl: json['update_url']?.toString() ??
          'https://play.google.com/store/apps/details?id=com.livetrainstation.raiilsaathi',
      title: json['title']?.toString(),
      description: json['description']?.toString(),
      whatsNew: list,
    );
  }

  /// Returns true if [latestVersion] is strictly newer than [currentVersion]
  static bool isNewer(String latest, String current) {
    try {
      final vLatest = _parseVersion(latest);
      final vCurrent = _parseVersion(current);
      for (int i = 0; i < 3; i++) {
        if (vLatest[i] > vCurrent[i]) return true;
        if (vLatest[i] < vCurrent[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Returns true if [currentVersion] is older than [minVersion] (meaning force update)
  static bool isBelowMin(String min, String current) {
    try {
      final vMin = _parseVersion(min);
      final vCurrent = _parseVersion(current);
      for (int i = 0; i < 3; i++) {
        if (vCurrent[i] < vMin[i]) return true;
        if (vCurrent[i] > vMin[i]) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static List<int> _parseVersion(String v) {
    final clean = v.split('+').first.replaceAll(RegExp(r'[^0-9.]'), '');
    final parts = clean.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts.take(3).toList();
  }
}
