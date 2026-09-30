import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/teacher/view_models/help_sheet_viewmodel.dart';

import '../../testing/tour_fakes.dart';
import 'demo_help.dart';

HelpSheetViewModel _viewModel() =>
    HelpSheetViewModel(section: demoSection, help: demoHelp);

void main() {
  test('shows the first hint, then one more each time', () {
    final viewModel = _viewModel();
    expect(viewModel.visibleHints, ['Nudge.']);
    expect(viewModel.hasMoreHints, isTrue);

    viewModel
      ..showAnotherHint()
      ..showAnotherHint()
      ..showAnotherHint();

    expect(viewModel.visibleHints, ['Nudge.', 'Closer.', 'Nearly the answer.']);
    expect(viewModel.hasMoreHints, isFalse);
  });

  test('a section without hints shows none', () {
    final viewModel = HelpSheetViewModel(
      section: demoSection,
      help: const SectionHelp(
        sectionId: 'demo.code',
        hints: [],
        walkthrough: [],
        mistakes: [],
        questions: [],
      ),
    );

    expect(viewModel.visibleHints, isEmpty);
    expect(viewModel.hasMoreHints, isFalse);
    expect(viewModel.hasWalkthrough, isFalse);
  });

  test('steps through the walkthrough and stops at both ends', () {
    final viewModel = _viewModel();
    expect(viewModel.sourceLines, ['void main() {', "  print('hi');", '}']);
    expect(viewModel.currentWalkthrough!.text, 'main starts here.');
    expect(viewModel.canGoBack, isFalse);

    viewModel
      ..nextWalkthrough()
      ..nextWalkthrough();

    expect(viewModel.walkthroughIndex, 1);
    expect(viewModel.currentWalkthrough!.lines, const LineRange(2, 3));
    expect(viewModel.canGoForward, isFalse);

    viewModel
      ..previousWalkthrough()
      ..previousWalkthrough();

    expect(viewModel.walkthroughIndex, 0);
  });

  test('a section without code has no walkthrough', () {
    final viewModel = HelpSheetViewModel(
      section: const Section(
        id: 'demo.intro',
        kind: SectionKind.text,
        title: 'Intro',
        body: 'Words.',
      ),
      help: demoHelp,
    );

    expect(viewModel.sourceLines, isEmpty);
    expect(viewModel.hasWalkthrough, isFalse);
    expect(viewModel.currentWalkthrough, isNull);
  });

  group('with a help gate', () {
    test('limited: no hint to begin with, and each one uses the budget', () {
      final gate = FakeHelpGate();
      final viewModel =
          HelpSheetViewModel(section: demoSection, help: demoHelp, gate: gate);
      expect(viewModel.isLimited, isTrue);
      expect(viewModel.visibleHints, isEmpty);

      viewModel.showAnotherHint();

      expect(viewModel.visibleHints, ['Nudge.']);
      expect(gate.usesLeft, 2);
    });

    test('locked: no more hints', () {
      final viewModel = HelpSheetViewModel(
        section: demoSection,
        help: demoHelp,
        gate: FakeHelpGate(usesLeft: 0),
      );
      expect(viewModel.canShowHint, isFalse);

      viewModel.showAnotherHint();

      expect(viewModel.visibleHints, isEmpty);
    });

    test('not limited: free help, as in a lesson', () {
      final gate = FakeHelpGate(isLimited: false);
      final viewModel =
          HelpSheetViewModel(section: demoSection, help: demoHelp, gate: gate)
            ..showAnotherHint();
      expect(viewModel.visibleHints, ['Nudge.', 'Closer.']);
      expect(gate.spent, 0);
    });
  });
}
