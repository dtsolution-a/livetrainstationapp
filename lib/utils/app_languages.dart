import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// One language the app can be shown in.
///
/// [available] is true once the matching `assets/translations/<code>.json`
/// exists and is complete; [reviewed] once it has been checked. Until then the
/// language is listed in the picker but cannot be selected in release builds (easy_localization
/// throws if a supported locale has no translation file, so unfinished
/// languages must stay out of [AppLanguages.supportedLocales]).
class AppLanguage {
  final String code;

  /// Name written in the language's own script, as shown in the picker.
  final String nativeName;
  final String englishName;
  final bool available;

  /// A native speaker has signed the translation off. Unreviewed languages are
  /// loadable (so they can be tested) but only selectable in debug builds.
  final bool reviewed;

  const AppLanguage(this.code, this.nativeName, this.englishName,
      {this.available = false, this.reviewed = false});

  Locale get locale => Locale(code);

  bool get selectable => available && (reviewed || kDebugMode);
}

class AppLanguages {
  AppLanguages._();

  /// Picker order requested by the product owner.
  static const all = <AppLanguage>[
    AppLanguage('hi', 'हिन्दी', 'Hindi', available: true, reviewed: true),
    AppLanguage('en', 'English', 'English', available: true, reviewed: true),
    AppLanguage('gu', 'ગુજરાતી', 'Gujarati', available: true, reviewed: true),
    AppLanguage('mr', 'मराठी', 'Marathi', available: true, reviewed: true),
    AppLanguage('bn', 'বাংলা', 'Bengali', available: true, reviewed: true),
    AppLanguage('te', 'తెలుగు', 'Telugu', available: true, reviewed: true),
    AppLanguage('pa', 'ਪੰਜਾਬੀ', 'Punjabi', available: true, reviewed: true),
    AppLanguage('or', 'ଓଡ଼ିଆ', 'Odia', available: true, reviewed: true),
  ];

  static List<Locale> get supportedLocales =>
      [for (final l in all) if (l.available) l.locale];

  static AppLanguage byCode(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all[1]);
}
