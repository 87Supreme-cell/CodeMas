import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';
import 'package:reading_good_code/domain/models/project.dart';

import '../../testing/project_fixture.dart';

final TourStop _predict = sampleProject.tour[1]; // greet.py lines 1-3
final TourStop _loop = sampleProject.tour[2]; // main.py lines 3-4
final TourStop _run = sampleProject.tour[3]; // main.py lines 1-4

TourAskContext _context(TourStop stop, {bool answered = false}) =>
    TourAskContext(
      project: sampleProject,
      stop: stop,
      fileText: sampleProjectTexts[stop.file]!,
      answered: answered,
    );

String _system(
  TourStop stop, {
  bool answered = false,
  int budget = groundingCharBudget,
}) =>
    buildTourGrounding(_context(stop, answered: answered), budget: budget)
        .system;

void main() {
  test('includes the stop, its marked lines, the files and the other stops',
      () {
    final system = _system(_loop);
    expect(system, contains('[[sample-project.loop]] The loop'));
    expect(system, contains('The loop greets each name in turn.'));
    expect(system, contains('> 3 | for name in ["Ada", "Grace"]:'));
    expect(system, contains('  1 | from greet import greet'));
    expect(
        system, contains('Files: src/greet.py, src/main.py, src/tour_run.py'));
    expect(system, contains('src/tour_run.py was written for this tour'));
    expect(system, contains('[[sample-project.intro]] Stop 1: Meet greet'));
    expect(system, contains('Beyond this lesson:'));
    expect(system, isNot(contains('Give hints only')));
  });

  test('an unanswered predict stop: hint-only, no whys, no last hint', () {
    final system = _system(_predict);
    expect(system, contains('Give hints only'));
    expect(system, contains('- "Hello, Ada!"'));
    expect(system, isNot(contains('Right answer')));
    expect(system, isNot(contains('That is only the name.')));
    expect(system, contains('Look at the last line of the function.'));
    expect(
        system, isNot(contains('It returns a string built with an f-string.')));
    expect(system, isNot(contains('Questions learners ask')));
  });

  test('an answered predict stop has the answer, the whys and all notes', () {
    final system = _system(_predict, answered: true);
    expect(system, isNot(contains('Give hints only')));
    expect(system, contains('Right answer: "Hello, Ada!"'));
    expect(system, contains('That is only the name.'));
    expect(system, contains('It returns a string built with an f-string.'));
    expect(system, contains('Questions learners ask'));
  });

  test('a run stop has its recorded output only once revealed', () {
    expect(_system(_run), isNot(contains('Hello, Grace!')));
    expect(
      _system(_run, answered: true),
      contains('Recorded output:\n```\nHello, Ada!\nHello, Grace!\n```'),
    );
  });

  test('every stop is citable and points back to the project', () {
    final citable = buildTourGrounding(_context(_predict)).citable;
    expect(citable.keys, [for (final stop in sampleProject.tour) stop.id]);
    final loop = citable['sample-project.loop']!;
    expect(loop.title, 'Stop 3: The loop');
    expect(loop.projectId, 'sample-project');
    expect(loop.lessonId, isNull);
  });

  test('over budget: drops nearby code and the stop list, never the stop', () {
    final system = _system(_loop, budget: 10);
    expect(system, contains('> 3 | for name in ["Ada", "Grace"]:'));
    expect(system, isNot(contains('  1 | from greet import greet')));
    expect(system, isNot(contains("# The tour's stops")));
  });
}
