import 'package:reading_good_code/domain/models/project.dart';

/// A made-up project for code, UI and CI tests; the real projects in
/// `content/projects/` are never used by tests.
const String sampleCommit = '0123456789abcdef0123456789abcdef01234567';

const String sampleGreetPy = 'def greet(name):\n'
    '    """Return a friendly greeting."""\n'
    '    return f"Hello, {name}!"\n';

const String sampleMainPy = 'from greet import greet\n'
    '\n'
    'for name in ["Ada", "Grace"]:\n'
    '    print(greet(name))\n';

const String sampleDriverPy = '# Written for this tour.\n'
    'from greet import greet\n'
    'print(greet("tour"))\n';

const String sampleLicence = 'MIT License\n'
    '\n'
    'Copyright (c) 2026 Sample Author\n'
    '\n'
    'Permission is hereby granted, free of charge, to any person obtaining '
    'a copy of this software.\n';

/// The fetched files of [sampleProject], by path (no driver).
const Map<String, String> sampleProjectFiles = {
  'src/greet.py': sampleGreetPy,
  'src/main.py': sampleMainPy,
};

/// What `ProjectRepository.getFiles` returns for [sampleProject]: the
/// fetched files plus the driver.
const Map<String, String> sampleProjectTexts = {
  ...sampleProjectFiles,
  'src/tour_run.py': sampleDriverPy,
};

Map<String, Object?> _help(String stopId, {bool withHints = true}) =>
    <String, Object?>{
      'sectionId': stopId,
      'hints': withHints
          ? <Object?>[
              'Look at the last line of the function.',
              'It returns a string built with an f-string.',
            ]
          : <Object?>[],
      'walkthrough': <Object?>[],
      'mistakes': <Object?>[],
      'questions': <Object?>[
        <String, Object?>{
          'question': 'Why read before running?',
          'answer': 'Reading tells you what to expect.',
        },
        <String, Object?>{
          'question': 'What is an f-string?',
          'answer': 'A string with values filled in between braces.',
        },
      ],
    };

Map<String, Object?> _choice(String id, String text, String why) =>
    <String, Object?>{'id': id, 'text': text, 'why': why};

/// A small, valid project file as decoded JSON: six stops (read, predict,
/// read, run, read on the driver, predict). Every call returns a fresh
/// copy, so a test can break one field.
Map<String, Object?> sampleProjectJson() => <String, Object?>{
      'schemaVersion': 6,
      'id': 'sample-project',
      'title': 'Sample greeter',
      'summary': 'Two tiny Python files that greet people.',
      'language': 'python',
      'repo': 'sample-owner/sample-repo',
      'commit': sampleCommit,
      'licence': 'MIT',
      'licenceFile': 'LICENSE',
      'copyright': 'Copyright (c) 2026 Sample Author',
      'files': <Object?>['src/greet.py', 'src/main.py'],
      'driver': <String, Object?>{
        'path': 'src/tour_run.py',
        'source': sampleDriverPy,
      },
      'tour': <Object?>[
        <String, Object?>{
          'id': 'sample-project.intro',
          'kind': 'read',
          'title': 'Meet greet',
          'file': 'src/greet.py',
          'lines': <Object?>[1, 1],
          'explanation': 'greet takes one name.',
          'help': _help('sample-project.intro', withHints: false),
        },
        <String, Object?>{
          'id': 'sample-project.greet',
          'kind': 'predict',
          'title': 'What greet returns',
          'file': 'src/greet.py',
          'lines': <Object?>[1, 3],
          'explanation': 'The last line builds the greeting.',
          'question': <String, Object?>{
            'prompt': 'What does greet("Ada") return?',
            'choices': <Object?>[
              _choice('a', '"Ada"', 'That is only the name.'),
              _choice('b', '"Hello, Ada!"',
                  'The f-string puts the name between Hello and the !.'),
              _choice('c', 'Nothing', 'The return line hands back a value.'),
            ],
            'correctChoiceId': 'b',
          },
          'help': _help('sample-project.greet'),
        },
        <String, Object?>{
          'id': 'sample-project.loop',
          'kind': 'read',
          'title': 'The loop',
          'file': 'src/main.py',
          'lines': <Object?>[3, 4],
          'explanation': 'The loop greets each name in turn.',
          'help': _help('sample-project.loop', withHints: false),
        },
        <String, Object?>{
          'id': 'sample-project.output',
          'kind': 'run',
          'title': 'Run main.py',
          'file': 'src/main.py',
          'lines': <Object?>[1, 4],
          'explanation': 'main.py imports greet and prints two greetings.',
          'run': <String, Object?>{
            'prompt': 'What will main.py print?',
            'files': <Object?>['src/greet.py', 'src/main.py'],
            'expectedOutput': 'Hello, Ada!\nHello, Grace!\n',
          },
          'help': _help('sample-project.output'),
        },
        <String, Object?>{
          'id': 'sample-project.driver',
          'kind': 'read',
          'title': 'The tour driver',
          'file': 'src/tour_run.py',
          'lines': <Object?>[1, 3],
          'explanation': 'A file written for this tour.',
          'help': _help('sample-project.driver', withHints: false),
        },
        <String, Object?>{
          'id': 'sample-project.wrap',
          'kind': 'predict',
          'title': 'How many lines',
          'file': 'src/main.py',
          'lines': <Object?>[3, 4],
          'explanation': 'Count the names.',
          'question': <String, Object?>{
            'prompt': 'How many lines does main.py print?',
            'choices': <Object?>[
              _choice('a', 'One', 'There are two names.'),
              _choice('b', 'Two', 'One line per name.'),
            ],
            'correctChoiceId': 'b',
          },
          'help': _help('sample-project.wrap'),
        },
      ],
    };

final Project sampleProject = Project.fromJson(sampleProjectJson());

/// [sampleProject] under another id, language or title, for lists of
/// several projects. Its stop ids follow the new id.
Project sampleProjectVariant({
  required String id,
  String language = 'python',
  String? title,
}) {
  final json = sampleProjectJson()
    ..['id'] = id
    ..['language'] = language;
  if (title != null) json['title'] = title;
  for (final stop
      in (json['tour']! as List<Object?>).cast<Map<String, Object?>>()) {
    final stopId =
        (stop['id']! as String).replaceFirst('sample-project.', '$id.');
    stop['id'] = stopId;
    (stop['help']! as Map<String, Object?>)['sectionId'] = stopId;
  }
  return Project.fromJson(json);
}
