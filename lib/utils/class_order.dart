/// Travel classes from the cheapest to the dearest, the way a passenger scans them:
/// sitting classes and sleeper first, then 3rd AC, 2nd AC, 1st AC.
const _order = ['2S', 'SL', 'FC', 'CC', '3E', '3A', 'EC', '2A', '1A', 'EA', 'VC', 'VS', 'EV', 'CH', 'SH'];

int classRank(String code) {
  final i = _order.indexOf(code);
  return i == -1 ? _order.length : i;
}

/// [classes] sorted cheapest first (unknown codes keep their relative order at the end).
List<String> sortClasses(Iterable<String> classes) {
  final list = classes.toList();
  final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
  indexed.sort((a, b) {
    final r = classRank(a.$2).compareTo(classRank(b.$2));
    return r != 0 ? r : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}
