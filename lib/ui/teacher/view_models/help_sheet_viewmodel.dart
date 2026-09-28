import 'package:flutter/foundation.dart';

import '../../../domain/models/lesson.dart';
import '../../../domain/models/teacher_notes.dart';

/// One section's help in the Ask-the-teacher sheet: hints one at a time,
/// and the walkthrough one range of lines at a time.
class HelpSheetViewModel extends ChangeNotifier {
  HelpSheetViewModel({required this.section, required this.help})
      : _hintsShown = help.hints.isEmpty ? 0 : 1;

  final Section section;
  final SectionHelp help;

  int _hintsShown;
  int _walkthroughIndex = 0;

  /// The hints shown so far: the first one to begin with.
  List<String> get visibleHints =>
      List<String>.unmodifiable(help.hints.take(_hintsShown));

  bool get hasMoreHints => _hintsShown < help.hints.length;

  void showAnotherHint() {
    if (!hasMoreHints) return;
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
