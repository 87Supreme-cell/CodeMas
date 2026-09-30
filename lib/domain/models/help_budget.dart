import 'json_fields.dart';

const Set<String> _budgetKeys = {'uses', 'since'};

/// A tour's shared help budget: [maxUses] uses, with one coming back every
/// [refillEvery] up to [maxUses]. It is counted from a saved time, so it
/// refills in real time, even while the app is closed.
class HelpBudget {
  const HelpBudget({required this.uses, required this.since});

  factory HelpBudget.full(DateTime now) =>
      HelpBudget(uses: maxUses, since: now);

  factory HelpBudget.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_budgetKeys);
    final uses = fields.integer('uses');
    if (uses > maxUses) {
      throw FormatException('"uses" must be at most $maxUses', uses);
    }
    final since = DateTime.tryParse(fields.string('since'));
    if (since == null) {
      throw const FormatException('"since" must be an ISO-8601 time');
    }
    return HelpBudget(uses: uses, since: since);
  }

  static const int maxUses = 3;
  static const Duration refillEvery = Duration(minutes: 10);

  /// Uses left at [since].
  final int uses;

  /// When [uses] was counted; the next use comes back [refillEvery] later.
  final DateTime since;

  /// This budget at [now], with every refill that has come due.
  HelpBudget at(DateTime now) {
    if (uses >= maxUses) return this;
    // A clock set back never makes the learner wait more than one refill.
    if (now.isBefore(since)) return HelpBudget(uses: uses, since: now);
    final refills =
        now.difference(since).inMicroseconds ~/ refillEvery.inMicroseconds;
    if (refills == 0) return this;
    if (uses + refills >= maxUses) return HelpBudget(uses: maxUses, since: now);
    return HelpBudget(
      uses: uses + refills,
      since: since.add(refillEvery * refills),
    );
  }

  int usesAt(DateTime now) => at(now).uses;

  /// Until the next use comes back; null when the budget is full.
  Duration? refillIn(DateTime now) {
    final current = at(now);
    if (current.uses >= maxUses) return null;
    return refillEvery - now.difference(current.since);
  }

  /// The budget after one use at [now]; null when none are left. Spending
  /// from full starts the refill clock; otherwise the time already waited
  /// still counts.
  HelpBudget? spend(DateTime now) {
    final current = at(now);
    if (current.uses == 0) return null;
    return HelpBudget(
      uses: current.uses - 1,
      since: current.uses >= maxUses ? now : current.since,
    );
  }

  Map<String, Object?> toJson() =>
      {'uses': uses, 'since': since.toUtc().toIso8601String()};
}
