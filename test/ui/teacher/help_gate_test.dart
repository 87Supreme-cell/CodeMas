import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/teacher/view_models/help_gate.dart';

void main() {
  test('countdownText shows minutes and seconds, rounding up', () {
    expect(
        countdownText(
            const Duration(minutes: 7, seconds: 41, milliseconds: 500)),
        '7:42');
    expect(countdownText(const Duration(minutes: 10)), '10:00');
    expect(countdownText(const Duration(seconds: 59, milliseconds: 1)), '1:00');
    expect(countdownText(Duration.zero), '0:00');
  });
}
