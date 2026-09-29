import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/fakes.dart';

final _codeSection = sampleLesson.sections[1]; // sample.code
final _codeHelp = sampleTeacherNotes.helpFor('sample.code')!;
final _round = sampleRoundLesson.sections
    .firstWhere((s) => s.kind == SectionKind.findMistake);

void main() {
  test('includes the section, its code, output and notes, and the others', () {
    final system = buildGrounding(
      AskContext(
        lesson: sampleLesson,
        section: _codeSection,
        help: _codeHelp,
        language: CodeLanguage.dart,
      ),
      readingKey: sampleGuide,
    ).system;
    expect(system, contains('[[sample.code]] Some code'));
    expect(system, contains("void main() => print('hi');"));
    expect(system, contains('Verified output:'));
    expect(system, contains('Look at what print is given.'));
    expect(system, contains('[[sample.intro]] Intro'));
    expect(system, contains('[[dart-sample-guide.key]] Key'));
    expect(system, contains('Beyond this lesson:'));
  });

  test('citable ids are the lesson sections and the reading key sections', () {
    final grounding = buildGrounding(
      AskContext(lesson: sampleLesson, section: _codeSection),
      readingKey: sampleGuide,
    );
    expect(grounding.citable.keys.toSet(), {
      'sample.intro',
      'sample.code',
      'sample.python',
      'dart-sample-guide.key',
    });
    expect(grounding.citable['sample.intro']!.lessonId, 'sample');
    expect(grounding.citable['dart-sample-guide.key']!.guideId,
        'dart-sample-guide');
  });

  test('an unanswered round hides the mistake and adds the hint-only rule', () {
    final system = buildGrounding(
      AskContext(lesson: sampleRoundLesson, section: _round),
    ).system;
    expect(system, contains('Give hints only'));
    expect(system, isNot(contains(_round.mistake!.explanation)));
    expect(system, isNot(contains(_round.mistake!.fixed)));
  });

  test('an answered round includes the mistake and the fix', () {
    final system = buildGrounding(
      AskContext(
          lesson: sampleRoundLesson, section: _round, roundAnswered: true),
    ).system;
    expect(system, isNot(contains('Give hints only')));
    expect(system, contains(_round.mistake!.explanation));
    expect(system, contains('line ${_round.mistake!.line}'));
  });

  test('over budget: drops the reading key and notes, never the section', () {
    final grounding = buildGrounding(
      AskContext(
        lesson: sampleLesson,
        section: _codeSection,
        help: _codeHelp,
        language: CodeLanguage.dart,
      ),
      readingKey: sampleGuide,
      budget: 10,
    );
    expect(grounding.system, contains("void main() => print('hi');"));
    expect(grounding.system, isNot(contains('dart-sample-guide.key')));
    expect(grounding.system, isNot(contains('main calls print')));
    expect(grounding.citable.containsKey('dart-sample-guide.key'), isFalse);
    expect(grounding.citable.containsKey('sample.code'), isTrue);
  });
}
