import 'package:flutter/foundation.dart';

import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';
import 'help_gate.dart';

/// One section's help in the Ask-the-teacher sheet: hints one at a time,
/// and the walkthrough one range of lines at a time.
class HelpSheetViewModel extends ChangeNotifier {
  HelpSheetViewModel({required this.section, required this.help, this.gate})
      : _hintsShown = help.hints.isEmpty || (gate?.isLimited ?? false) ? 0 : 1;

  final Section section;
  final SectionHelp help;

  /// Set on a tour stop; null in lessons.
  final HelpGate? gate;

  int _hintsShown;
  int _walkthroughIndex = 0;

  /// The hints shown so far: the first one to begin with, or none when help
  /// is limited.
  List<String> get visibleHints =>
      List<String>.unmodifiable(help.hints.take(_hintsShown));

  bool get hasMoreHints => _hintsShown < help.hints.length;

  /// Before the answer on a tour stop: only hints and the AI box show, and
  /// no hint is shown for free.
  bool get isLimited => gate?.isLimited ?? false;

  bool get isLocked => gate?.isLocked ?? false;

  bool get canShowHint => hasMoreHints && !isLocked;

  void showAnotherHint() {
    if (!hasMoreHints) return;
    if (gate case final gate? when !gate.trySpend()) return;
    _hintsShown++;
    notifyListeners();
  }

  /// The section's code, line by line; empty for sections without code.
  List<String> get sourceLines {
    final code = section.code;
    return code == null ? const [] : codeLines(code.source);
  }

  bool get hasWalkthrough =>
      help.walkthrough.isNotEmpty && sourceLines.isNotEmpty;

  int get walkthroughIndex => _walkthroughIndex;

  Walkthrough? get currentWalkthrough =>
      hasWalkthrough ? help.walkthrough[_walkthroughIndex] : null;

  bool get canGoBack => _walkthroughIndex > 0;

  bool get canGoForward => _walkthroughIndex < help.walkthrough.length - 1;

  void nextWalkthrough() {
    if (!canGoForward) return;
    _walkthroughIndex++;
    notifyListeners();
  }

  void previousWalkthrough() {
    if (!canGoBack) return;
    _walkthroughIndex--;
    notifyListeners();
  }
}
