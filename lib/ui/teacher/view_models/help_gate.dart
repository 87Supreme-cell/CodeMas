import 'package:flutter/foundation.dart';

/// Limits help in the Ask the teacher sheet on a tour stop the learner
/// hasn't answered yet: each hint or question uses one of the tour's help
/// uses, and only hints and the AI box show. Lessons pass no gate.
abstract interface class HelpGate implements Listenable {
  /// Help is limited now: a scored stop not yet answered or revealed.
  bool get isLimited;

  int get usesLeft;

  int get maxUses;

  /// Until the next use comes back; null when the budget is full.
  Duration? get refillIn;

  /// Limited, with no uses left.
  bool get isLocked;

  /// Uses one help use. True when help may be given: always when not
  /// limited, and when a use was left to spend.
  bool trySpend();

  /// Re-reads the clock so a refill shows; the sheet calls it every second.
  void refresh();
}

/// "7:42": minutes and seconds left, rounded up to a whole second.
String countdownText(Duration left) {
  final milliseconds = left.inMilliseconds;
  final seconds = milliseconds <= 0 ? 0 : (milliseconds + 999) ~/ 1000;
  return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
