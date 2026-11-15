import 'package:flutter/material.dart';

/// One language the app can be shown in.
///
/// [available] is flipped to true only once the matching
/// `assets/translations/<code>.json` is complete and reviewed. Until then the
/// language is listed in the picker but cannot be selected (easy_localization
/// throws if a supported locale has no translation file, so unfinished
/// languages must stay out of [AppLanguages.supportedLocales]).
class AppLanguage {
  final String code;

  /// Name written in the language's own script, as shown in the picker.
  final String nativeName;
  final String englishName;
  final bool available;

  const AppLanguage(this.code, this.nativeName, this.englishName, {this.available = false});

  Locale get locale => Locale(code);
}

class AppLanguages {
  AppLanguages._();

  /// Picker order requested by the product owner.
  static const all = <AppLanguage>[
    AppLanguage('hi', 'हिन्दी', 'Hindi', available: true),
    AppLanguage('en', 'English', 'English', available: true),
    AppLanguage('gu', 'ગુજરાતી', 'Gujarati'),
    AppLanguage('mr', 'मराठी', 'Marathi'),
    AppLanguage('bn', 'বাংলা', 'Bengali'),
    AppLanguage('te', 'తెలుగు', 'Telugu'),
    AppLanguage('pa', 'ਪੰਜਾਬੀ', 'Punjabi'),
    AppLanguage('or', 'ଓଡ଼ିଆ', 'Odia'),
  ];

  static List<Locale> get supportedLocales =>
      [for (final l in all) if (l.available) l.locale];

  static AppLanguage byCode(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all[1]);
}
