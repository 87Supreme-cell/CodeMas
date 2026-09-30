import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

import '../../testing/project_fixture.dart';

Map<String, Object?> _stop(Map<String, Object?> json, int index) =>
    (json['tour']! as List<Object?>)[index]! as Map<String, Object?>;

void main() {
  test('parses the fixture project', () {
    final project = Project.fromJson(sampleProjectJson());

    expect(project.id, 'sample-project');
    expect(project.language, CodeLanguage.python);
    expect(project.files, ['src/greet.py', 'src/main.py']);
    expect(project.driver!.path, 'src/tour_run.py');
    expect(
        project.allPaths, ['src/greet.py', 'src/main.py', 'src/tour_run.py']);
    expect(project.isDriver('src/tour_run.py'), isTrue);
    expect(project.tour.map((s) => s.kind), [
      StopKind.read,
      StopKind.predict,
      StopKind.read,
      StopKind.run,
      StopKind.read,
      StopKind.predict,
    ]);
    final predict = project.tour[1];
    expect(predict.lines, const LineRange(1, 3));
    expect(predict.question!.correctChoice.text, '"Hello, Ada!"');
    expect(predict.question!.isCorrect('a'), isFalse);
    expect(predict.help.sectionId, 'sample-project.greet');
    expect(predict.isScored, isTrue);
    expect(project.tour.first.isScored, isFalse);
    final run = project.tour[3].run!;
    expect(run.entry, 'src/main.py');
    expect(run.folder, 'src/');
    expect(run.relativePath('src/greet.py'), 'greet.py');
    expect(project.indexOfStop('sample-project.loop'), 2);
    expect(project.stopById('sample-project.nope'), isNull);
  });

  test('builds the jsDelivr and GitHub links from the pinned commit', () {
    expect(
      sampleProject.fileUrl('src/greet.py').toString(),
      'https://cdn.jsdelivr.net/gh/sample-owner/sample-repo@$sampleCommit/src/greet.py',
    );
    expect(sampleProject.originalUrl,
        'https://github.com/sample-owner/sample-repo/tree/$sampleCommit');
  });

  test('a run entry at the top level has an empty folder', () {
    const run = RecordedRun(
      prompt: 'p',
      files: ['src/index.ts', 'tour.ts'],
      expectedOutput: 'x\n',
    );
    expect(run.entry, 'tour.ts');
    expect(run.folder, '');
    expect(run.relativePath('src/index.ts'), 'src/index.ts');
  });

  group('rejects', () {
    void expectRejected(void Function(Map<String, Object?> json) breakIt) {
      final json = sampleProjectJson();
      breakIt(json);
      expect(() => Project.fromJson(json), throwsFormatException);
    }

    test(
        'schemaVersion 5', () => expectRejected((j) => j['schemaVersion'] = 5));
    test(
        'an unknown key', () => expectRejected((j) => j['tuor'] = <Object?>[]));
    test('a language projects cannot use',
        () => expectRejected((j) => j['language'] = 'java'));
    test('a predict stop without a question',
        () => expectRejected((j) => _stop(j, 1).remove('question')));
    test('a read stop with a run', () {
      expectRejected((j) => _stop(j, 0)['run'] = _stop(j, 3)['run']);
    });
    test('a stop id without the project prefix',
        () => expectRejected((j) => _stop(j, 0)['id'] = 'other.intro'));
    test('lines that end before they start',
        () => expectRejected((j) => _stop(j, 0)['lines'] = <Object?>[3, 1]));
    test('a correctChoiceId that names no choice', () {
      expectRejected((j) {
        (_stop(j, 1)['question']! as Map<String, Object?>)['correctChoiceId'] =
            'z';
      });
    });
    test('more than four choices', () {
      expectRejected((j) {
        final question = _stop(j, 1)['question']! as Map<String, Object?>;
        final choices = question['choices']! as List<Object?>;
        question['choices'] = <Object?>[
          ...choices,
          <String, Object?>{'id': 'd', 'text': 'd', 'why': 'd'},
          <String, Object?>{'id': 'e', 'text': 'e', 'why': 'e'},
        ];
      });
    });
    test('a choice without a why', () {
      expectRejected((j) {
        final question = _stop(j, 1)['question']! as Map<String, Object?>;
        ((question['choices']! as List<Object?>).first! as Map<String, Object?>)
            .remove('why');
      });
    });
  });
}
