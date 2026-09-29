/// How one line of a find-the-mistake round looks once the round is played.
enum LineMark {
  /// Untouched, or the round hasn't been played yet.
  none,

  /// The learner tapped the right line.
  found,

  /// The learner tapped this line, but the mistake is elsewhere.
  picked,

  /// The line with the mistake, which the learner missed.
  missed,
}

/// The state of one find-the-mistake round: which line has the mistake and
/// which line the learner tapped. The first tap locks the round; later taps
/// change nothing. Like predictions, it lives only as long as the lesson
/// screen and is never saved.
class MistakeRound {
  const MistakeRound({required this.mistakeLine, this.tappedLine});

  final int mistakeLine;
  final int? tappedLine;

  bool get isLocked => tappedLine != null;

  bool get isRight => tappedLine == mistakeLine;

  /// The round after tapping [line]: locked on the first tap, unchanged
  /// after that.
  MistakeRound tap(int line) => isLocked
      ? this
      : MistakeRound(mistakeLine: mistakeLine, tappedLine: line);

  LineMark markFor(int line) {
    if (!isLocked) return LineMark.none;
    if (line == mistakeLine) return isRight ? LineMark.found : LineMark.missed;
    if (line == tappedLine) return LineMark.picked;
    return LineMark.none;
  }
}
