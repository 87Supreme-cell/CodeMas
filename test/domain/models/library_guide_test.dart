import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/library_guide.dart';

Map<String, Object?> _validJson() => {
      'schemaVersion': 3,
      'id': 'python-reading-key',
      'languageId': 'python',
      'title': 'Reading Python at a glance',
      'summary': 'One sentence.',
      'sections': [
        {
          'id': 'python-reading-key.syntax',
          'kind': 'checklist',
          'title': 'Syntax',
          'body': 'Body.',
          'items': ['def declares a function'],
        },
      ],
    };

void main() {
  test('parses a valid guide', () {
    final guide = LibraryGuide.fromJson(_validJson());

    expect(guide.id, 'python-reading-key');
    expect(guide.language, CodeLanguage.python);
    expect(guide.sections.single.items, ['def declares a function']);
  });

  test('rejects a section id that does not start with the guide id', () {
    final json = _validJson();
    ((json['sections']! as List<Object?>).first! as Map<String, Object?>)['id'] =
        'other.syntax';

    expect(() => LibraryGuide.fromJson(json), throwsFormatException);
  });

  test('rejects an unknown language', () {
    expect(
      () => LibraryGuide.fromJson(_validJson()..['languageId'] = 'cobol'),
      throwsFormatException,
    );
  });
}
