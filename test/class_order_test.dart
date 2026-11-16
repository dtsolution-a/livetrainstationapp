import 'package:flutter_test/flutter_test.dart';
import 'package:raiilsaathi/utils/class_order.dart';

void main() {
  test('cheapest first: sleeper, 3rd AC, 2nd AC, 1st AC', () {
    expect(sortClasses(['1A', '2A', '3A', 'SL']), ['SL', '3A', '2A', '1A']);
    expect(sortClasses(['1A', '2A', '3A']), ['3A', '2A', '1A']);
  });

  test('sitting classes come before sleeper and AC', () {
    expect(sortClasses(['3A', 'SL', '2S', 'CC']), ['2S', 'SL', 'CC', '3A']);
    expect(sortClasses(['EC', 'CC']), ['CC', 'EC']);
  });

  test('unknown classes go last in their original order', () {
    expect(sortClasses(['ZZ', '1A', 'QQ', 'SL']), ['SL', '1A', 'ZZ', 'QQ']);
  });

  test('empty and duplicates are fine', () {
    expect(sortClasses([]), isEmpty);
    expect(sortClasses(['SL', 'SL']), ['SL', 'SL']);
  });
}
