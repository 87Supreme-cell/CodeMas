// Checks every real file in content/ against docs/contract.md, including the
// cross-file rules a single model can't see (ids match file names, quizzes
// point at real lessons, section ids are unique across all content).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/language_profile.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/library_guide.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/schema_version.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/domain/project_check.dart';
import 'package:reading_good_code/domain/teacher_notes_check.dart';

Map<String, Map<String, Object?>> _readDirectory(String path) => {
      for (final file in Directory(path)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')))
        file.uri.pathSegments.last.replaceAll('.json', ''):
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
    };

/// Guide files keyed by `<folder>/<file name>`, since guides live in one
/// folder per language.
Map<String, Map<String, Object?>> _readGuides() => {
      for (final file in Directory('content/library')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.json')))
        '${file.parent.uri.pathSegments.where((s) => s.isNotEmpty).last}/'
                '${file.uri.pathSegments.last.replaceAll('.json', '')}':
            jsonDecode(file.readAsStringSync()) as Map<String, Object?>,
    };

void main() {
  final lessonJson = _readDirectory('content/lessons');
  final quizJson = _readDirectory('content/quizzes');

  test('there is at least one lesson', () {
    expect(lessonJson, isNotEmpty);
  });

  group('lessons', () {
    final lessons = {
      for (final entry in lessonJson.entries)
        entry.key: Lesson.fromJson(entry.value),
    };

    test('each id equals its file name', () {
      for (final MapEntry(key: fileName, value: lesson) in lessons.entries) {
        expect(lesson.id, fileName);
      }
    });

    test('order values are unique', () {
      final orders = lessons.values.map((l) => l.order).toList();
      expect(orders.toSet(), hasLength(orders.length));
    });

    test('section ids are unique across all lessons', () {
      final ids = [
        for (final lesson in lessons.values)
          for (final section in lesson.sections) section.id,
      ];
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('each quizId points at an existing quiz for that lesson', () {
      for (final lesson in lessons.values) {
        expect(quizJson.keys, contains(lesson.quizId));
        expect(Quiz.fromJson(quizJson[lesson.quizId]!).lessonId, lesson.id);
      }
    });
  });

  group('find the mistake', () {
    // Every rule inside a round (line, fixed, changedLines,
    // validatorMessage) is checked by Lesson.fromJson above; these are the
    // rules that need to see a whole lesson or guide.
    final lessons = {
      for (final entry in lessonJson.entries)
        entry.key: Lesson.fromJson(entry.value),
    };

    test('html and json code appears in lessons only in findMistake rounds',
        () {
      for (final lesson in lessons.values) {
        for (final section in lesson.sections) {
          final language = section.code?.language;
          if (!findMistakeLanguages.contains(language)) continue;
          expect(section.kind, SectionKind.findMistake,
              reason: '${section.id}: ${language!.name} code belongs in a '
                  'findMistake round');
        }
      }
    });

    test('only lessons with a findMistake round use schemaVersion 5', () {
      for (final MapEntry(key: fileName, value: lesson) in lessons.entries) {
        final hasRound =
            lesson.sections.any((s) => s.kind == SectionKind.findMistake);
        final usesRoundVersion =
            lessonJson[fileName]!['schemaVersion'] == findMistakeSinceVersion;
        expect(usesRoundVersion, hasRound,
            reason: 'content/lessons/$fileName.json: schemaVersion '
                '$findMistakeSinceVersion is for lessons with rounds');
      }
    });
  });

  group('quizzes', () {
    test('each id equals its file name and points at a real lesson', () {
      for (final MapEntry(key: fileName, value: json) in quizJson.entries) {
        final quiz = Quiz.fromJson(json);
        expect(quiz.id, fileName);
        expect(lessonJson.keys, contains(quiz.lessonId));
      }
    });

    test('question ids are unique within each quiz', () {
      for (final json in quizJson.values) {
        final ids = Quiz.fromJson(json).questions.map((q) => q.id).toList();
        expect(ids.toSet(), hasLength(ids.length));
      }
    });
  });

  group('languages', () {
    final profiles = {
      for (final entry in _readDirectory('content/languages').entries)
        entry.key: LanguageProfile.fromJson(entry.value),
    };

    test('every code language has a profile named after it', () {
      expect(profiles.keys.toSet(),
          CodeLanguage.values.map((l) => l.name).toSet());
      for (final MapEntry(key: fileName, value: profile) in profiles.entries) {
        expect(profile.language.name, fileName);
      }
    });
  });

  group('library', () {
    final guideJson = _readGuides();
    final guides = {
      for (final entry in guideJson.entries)
        entry.key: LibraryGuide.fromJson(entry.value),
    };

    test('each guide id equals its file name and its folder is its language',
        () {
      for (final MapEntry(key: path, value: guide) in guides.entries) {
        final [folder, fileName] = path.split('/');
        expect(guide.id, fileName);
        expect(guide.language.name, folder);
      }
    });

    test('guides have no findMistake rounds', () {
      for (final guide in guides.values) {
        for (final section in guide.sections) {
          expect(section.kind, isNot(SectionKind.findMistake),
              reason: '${section.id}: rounds belong in lessons');
        }
      }
    });

    test('guide code has no expectedOutput: CI never runs it', () {
      for (final guide in guides.values) {
        for (final section in guide.sections) {
          expect(section.code?.expectedOutput, isNull,
              reason: '${section.id}: guide code is not run, so its output '
                  'would be unverified');
        }
      }
    });

    test('guide ids are unique', () {
      final ids = guides.values.map((g) => g.id).toList();
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('section ids are unique across lessons and guides', () {
      final ids = [
        for (final json in lessonJson.values)
          for (final section in Lesson.fromJson(json).sections) section.id,
        for (final guide in guides.values)
          for (final section in guide.sections) section.id,
      ];
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('every library folder is listed as an asset in pubspec.yaml', () {
      // Flutter asset folders aren't recursive, so each needs its own entry.
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final folder
          in Directory('content/library').listSync().whereType<Directory>()) {
        final name = folder.uri.pathSegments.where((s) => s.isNotEmpty).last;
        expect(pubspec, contains('- content/library/$name/'));
      }
    });
  });

  group('teacher notes', () {
    // Optional per lesson: the folder may hold no JSON files yet. Read as
    // text, so a file that isn't valid JSON fails its own check by path.
    final teacherFiles = Directory('content/teacher').existsSync()
        ? [
            for (final file in Directory('content/teacher')
                .listSync()
                .whereType<File>()
                .where((f) => f.path.endsWith('.json')))
              file,
          ]
        : const <File>[];

    test('each file names an existing lesson and passes checkTeacherNotes', () {
      for (final file in teacherFiles) {
        final fileName = file.uri.pathSegments.last.replaceAll('.json', '');
        final path = 'content/teacher/$fileName.json';
        expect(lessonJson.keys, contains(fileName),
            reason: '$path names no lesson');
        try {
          final json =
              jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
          final lesson = Lesson.fromJson(lessonJson[fileName]!);
          final quiz = Quiz.fromJson(quizJson[lesson.quizId]!);
          expect(checkTeacherNotes(TeacherNotes.fromJson(json), lesson, quiz),
              isEmpty,
              reason: path);
        } on TestFailure {
          rethrow;
        } on Object catch (error) {
          fail('$path: $error');
        }
      }
    });

    test('the teacher folder is listed as an asset in pubspec.yaml', () {
      expect(File('pubspec.yaml').readAsStringSync(),
          contains('- content/teacher/'));
    });
  });

  group('projects', () {
    // Optional: the folder may hold no JSON files (tests use the fixture
    // project, never these). Read as text, so a file that isn't valid JSON
    // fails its own check by path.
    final projectFiles = Directory('content/projects').existsSync()
        ? [
            for (final file in Directory('content/projects')
                .listSync()
                .whereType<File>()
                .where((f) => f.path.endsWith('.json')))
              file,
          ]
        : const <File>[];

    test('each file is named after its id and passes checkProject', () {
      for (final file in projectFiles) {
        final fileName = file.uri.pathSegments.last.replaceAll('.json', '');
        final path = 'content/projects/$fileName.json';
        try {
          final project = Project.fromJson(
              jsonDecode(file.readAsStringSync()) as Map<String, Object?>);
          expect(project.id, fileName, reason: path);
          expect(checkProject(project), isEmpty, reason: path);
        } on TestFailure {
          rethrow;
        } on Object catch (error) {
          fail('$path: $error');
        }
      }
    });

    test('the projects folder exists and is listed in pubspec.yaml', () {
      expect(Directory('content/projects').existsSync(), isTrue);
      expect(File('pubspec.yaml').readAsStringSync(),
          contains('- content/projects/'));
    });

    test('only project files use schemaVersion $projectsSinceVersion', () {
      final others = [
        ...lessonJson.values,
        ...quizJson.values,
        ..._readDirectory('content/languages').values,
        ..._readGuides().values,
        ..._readDirectory('content/teacher').values,
      ];
      for (final json in others) {
        expect(json['schemaVersion'], lessThan(projectsSinceVersion));
      }
    });
  });
}
