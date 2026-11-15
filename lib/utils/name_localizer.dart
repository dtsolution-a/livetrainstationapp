import '../services/station_lookup_service.dart';

/// Swaps the English station / train names in API responses for the bundled
/// names of the active language, keyed by station code / train number.
///
/// English needs nothing, and Hindi names already come from the server
/// (`?lang=hi`), so both pass through untouched. For the other languages the
/// server only knows English, so models call these helpers while parsing.
/// Anything without an entry (or before the language tables finish loading)
/// keeps its English name.
class NameLocalizer {
  NameLocalizer._();

  static String lang = 'en';

  static bool get _active => lang != 'en' && lang != 'hi';

  static String station(String code, String name) {
    if (!_active || code.isEmpty) return name;
    return StationLookupService.instance.stationName(code, name, lang);
  }

  static String train(String number, String name) {
    if (!_active || number.isEmpty) return name;
    return StationLookupService.instance.trainName(number, name, lang);
  }
}
