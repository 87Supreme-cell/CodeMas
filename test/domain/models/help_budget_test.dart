import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/help_budget.dart';

final _t0 = DateTime.utc(2026, 9, 29, 12);

DateTime _after(int minutes, [int seconds = 0]) =>
    _t0.add(Duration(minutes: minutes, seconds: seconds));

HelpBudget _spent(int times) {
  var budget = HelpBudget.full(_t0);
  for (var i = 0; i < times; i++) {
    budget = budget.spend(_t0)!;
  }
  return budget;
}

void main() {
  test('a full budget has 3 uses and nothing to wait for', () {
    final budget = HelpBudget.full(_t0);
    expect(budget.usesAt(_after(60)), 3);
    expect(budget.refillIn(_t0), isNull);
  });

  test('the first use starts the 10-minute refill clock', () {
    final budget = HelpBudget.full(_t0).spend(_t0)!;
    expect(budget.usesAt(_t0), 2);
    expect(budget.refillIn(_after(2, 18)),
        const Duration(minutes: 7, seconds: 42));
  });

  test('refills one use per 10 minutes, up to 3', () {
    final empty = _spent(3);
    expect(empty.usesAt(_t0), 0);
    expect(empty.usesAt(_after(9, 59)), 0);
    expect(empty.usesAt(_after(10)), 1);
    expect(empty.usesAt(_after(25)), 2);
    expect(empty.refillIn(_after(25)), const Duration(minutes: 5));
    expect(empty.usesAt(_after(30)), 3);
    expect(empty.usesAt(_after(120)), 3);
    expect(empty.refillIn(_after(120)), isNull);
  });

  test('spending keeps the time already waited for the next refill', () {
    final later = _spent(3).at(_after(15)).spend(_after(15))!;
    expect(later.uses, 0);
    expect(later.refillIn(_after(15)), const Duration(minutes: 5));
  });

  test('nothing to spend when the budget is empty', () {
    expect(_spent(3).spend(_t0), isNull);
  });

  test('a clock set back never makes the wait longer than one refill', () {
    final budget = HelpBudget(uses: 0, since: _after(600));
    expect(budget.refillIn(_t0), HelpBudget.refillEvery);
  });

  test('round-trips through JSON and rejects bad values', () {
    final budget = _spent(2);
    final back = HelpBudget.fromJson(budget.toJson());
    expect((back.uses, back.since), (1, _t0));
    expect(() => HelpBudget.fromJson({'uses': 4, 'since': '$_t0'}),
        throwsFormatException);
    expect(() => HelpBudget.fromJson({'uses': 1, 'since': 'soon'}),
        throwsFormatException);
  });
}
