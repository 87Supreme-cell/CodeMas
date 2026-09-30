import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/utils/long_date.dart';

void main() {
  test('day, month name and year, by the local calendar', () {
    expect(longDate(DateTime(2026, 9, 30, 12)), '30 September 2026');
    expect(longDate(DateTime(2027, 1, 1)), '1 January 2027');
    expect(longDate(DateTime(2026, 12, 31, 23, 59)), '31 December 2026');
  });
}
