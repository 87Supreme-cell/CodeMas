import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/project_check.dart';

import '../testing/project_fixture.dart';

List<Object?> _tour(Map<String, Object?> json) =>
    json['tour']! as List<Object?>;

Map<String, Object?> _stop(Map<String, Object?> json, int index) =>
    _tour(json)[index]! as Map<String, Object?>;

Map<String, Object?> _help(Map<String, Object?> json, int index) =>
    _stop(json, index)['help']! as Map<String, Object?>;

List<String> _problems(void Function(Map<String, Object?> json) breakIt) {
  final json = sampleProjectJson();
  breakIt(json);
  return checkProject(Project.fromJson(json));
}

Matcher _mentions(String text) => contains(contains(text));

void main() {
  test('the fixture project passes', () {
    expect(checkProject(sampleProject), isEmpty);
    expect(checkProjectFiles(sampleProject, sampleProjectTexts), isEmpty);
  });

  group('checkProject', () {
    test('a licence outside the allowed four', () {
      expect(_problems((j) => j['licence'] = 'Apache-2.0'),
          _mentions('licence "Apache-2.0"'));
    });

    test('a commit that is not a full SHA', () {
      expect(
          _problems((j) => j['commit'] = 'abc123'), _mentions('40-character'));
    });

    test('a repo that is not owner/name', () {
      expect(_problems((j) => j['repo'] = 'nope'), _mentions('repo "nope"'));
    });

    test('a file with the wrong extension', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'a.txt']),
        _mentions('a.txt: files in a Python project end in .py'),
      );
    });

    test('eight paths counting the driver', () {
      expect(
        _problems((j) => j['files'] = <Object?>[
              for (var i = 0; i < 5; i++) 'src/f$i.py',
              'src/greet.py',
              'src/main.py',
            ]),
        _mentions('at most 7'),
      );
    });

    test('a driver that is also a listed file', () {
      expect(
        _problems((j) => j['files'] = <Object?>[
              'src/greet.py',
              'src/main.py',
              'src/tour_run.py'
            ]),
        _mentions('listed once'),
      );
    });

    test('a driver over 20 lines', () {
      expect(
        _problems((j) => (j['driver']! as Map<String, Object?>)['source'] =
            List.filled(21, 'print(1)').join('\n')),
        _mentions('at most 20'),
      );
    });

    test('too few stops', () {
      expect(_problems((j) => _tour(j).removeLast()), _mentions('6 to 10'));
    });

    test('no run stop', () {
      expect(
        _problems((j) {
          _tour(j).removeAt(3);
          _tour(j).add(<String, Object?>{
            ..._stop(j, 0),
            'id': 'sample-project.extra',
            'help': <String, Object?>{
              ..._help(j, 0),
              'sectionId': 'sample-project.extra',
            },
          });
        }),
        _mentions('at least one run stop'),
      );
    });

    test('a slug that is not kebab-case', () {
      expect(
        _problems((j) {
          _stop(j, 0)['id'] = 'sample-project.Intro_1';
          _help(j, 0)['sectionId'] = 'sample-project.Intro_1';
        }),
        _mentions('kebab-case'),
      );
    });

    test('a stop on a file the project does not list', () {
      expect(_problems((j) => _stop(j, 0)['file'] = 'src/other.py'),
          _mentions('is not one of the project'));
    });

    test('driver lines past its end', () {
      expect(_problems((j) => _stop(j, 4)['lines'] = <Object?>[1, 9]),
          _mentions('go past line 3'));
    });

    test('help for another stop', () {
      expect(_problems((j) => _help(j, 1)['sectionId'] = 'sample-project.x'),
          _mentions('help.sectionId'));
    });

    test('a predict stop with one hint', () {
      expect(
        _problems((j) => _help(j, 1)['hints'] = <Object?>['Only one.']),
        _mentions('2 to 3 hints'),
      );
    });

    test('a walkthrough in a stop', () {
      expect(
        _problems((j) => _help(j, 1)['walkthrough'] = <Object?>[
              <String, Object?>{
                'lines': <Object?>[1, 1],
                'text': 'x'
              },
            ]),
        _mentions('walkthrough must be empty'),
      );
    });

    test('one learner question', () {
      expect(
        _problems(
            (j) => (_help(j, 1)['questions']! as List<Object?>).removeLast()),
        _mentions('2 to 4 learner questions'),
      );
    });

    test('a run file outside the entry folder', () {
      expect(
        _problems((j) {
          j['files'] = <Object?>['src/greet.py', 'src/main.py', 'lib/x.py'];
          (_stop(j, 3)['run']! as Map<String, Object?>)['files'] = <Object?>[
            'lib/x.py',
            'src/main.py'
          ];
        }),
        _mentions('must be in "src/"'),
      );
    });

    // Controller ruling: file paths become jsDelivr URL paths, so
    // `_checkPaths` also rejects any path (in files, the driver path, or a
    // stop/run file) that isn't a plain relative path.
    test('a path with a leading .. segment', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', '../x.py']),
        _mentions('../x.py: paths must be plain relative paths'),
      );
    });

    test('a path with a leading slash', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', '/x.py']),
        _mentions('/x.py: paths must be plain relative paths'),
      );
    });

    test('a path with a backslash', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'a\\b.py']),
        _mentions(r'a\b.py: paths must be plain relative paths'),
      );
    });

    test('a path with a question mark', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'x?.py']),
        _mentions('x?.py: paths must be plain relative paths'),
      );
    });

    test('a path with a hash', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'x#.py']),
        _mentions('x#.py: paths must be plain relative paths'),
      );
    });

    test('a path with a percent-encoded space', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'x%20.py']),
        _mentions('x%20.py: paths must be plain relative paths'),
      );
    });

    test('a path with a real space', () {
      expect(
        _problems((j) => j['files'] = <Object?>[
              'src/greet.py',
              'src/main.py',
              'src/my file.py'
            ]),
        _mentions('src/my file.py: paths must be plain relative paths'),
      );
    });

    test('a path with an empty segment', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'a//b.py']),
        _mentions('a//b.py: paths must be plain relative paths'),
      );
    });

    test('a path with a . segment', () {
      expect(
        _problems((j) =>
            j['files'] = <Object?>['src/greet.py', 'src/main.py', 'a/./b.py']),
        _mentions('a/./b.py: paths must be plain relative paths'),
      );
    });
  });

  group('checkProjectFiles', () {
    test('a file with no text', () {
      final texts = {...sampleProjectTexts}..remove('src/main.py');
      expect(checkProjectFiles(sampleProject, texts),
          _mentions('src/main.py: no text'));
    });

    test('stop lines past the end of the fetched file', () {
      final texts = {...sampleProjectTexts, 'src/main.py': 'a\nb\n'};
      expect(checkProjectFiles(sampleProject, texts),
          _mentions('go past line 2, the last line of src/main.py'));
    });

    test('more than 400 lines in all', () {
      final texts = {
        ...sampleProjectTexts,
        'src/main.py': List.filled(400, 'pass').join('\n'),
      };
      expect(checkProjectFiles(sampleProject, texts), _mentions('at most 400'));
    });
  });

  test('importSpecifiers finds import, export-from and require', () {
    const source = "import mitt from './src/index';\n"
        "import type { Emitter } from \"mitt\";\n"
        "export { x } from '../x';\n"
        "import './side-effect';\n"
        "const fs = require('fs');\n";
    expect(importSpecifiers(source),
        ['./src/index', 'mitt', '../x', './side-effect', 'fs']);
  });
}
