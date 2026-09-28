import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/language_profile.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

Map<String, Object?> _validJson() => {
      'schemaVersion': 3,
      'id': 'python',
      'name': 'Python',
      'tagline': 'Readable and everywhere.',
      'usedFor': ['Data', 'Scripts', 'Web back ends'],
      'pros': ['Readable', 'Big ecosystem', 'Fast to write'],
      'cons': ['Slower', 'Optional types', 'Packaging'],
      'links': [
        {
          'label': 'Python',
          'url': 'https://www.python.org/',
          'kind': 'official-site',
        },
        {
          'label': 'Python docs',
          'url': 'https://docs.python.org/3/',
          'kind': 'docs',
        },
      ],
    };

Map<String, Object?> _link(Map<String, Object?> json, int index) =>
    (json['links']! as List<Object?>)[index]! as Map<String, Object?>;

void main() {
  test('parses a valid profile', () {
    final profile = LanguageProfile.fromJson(_validJson());

    expect(profile.language, CodeLanguage.python);
    expect(profile.name, 'Python');
    expect(profile.usedFor, hasLength(3));
    expect(profile.officialSite.url, 'https://www.python.org/');
    expect(profile.links[1].kind, LinkKind.docs);
  });

  test('rejects a link that is not https', () {
    final json = _validJson();
    _link(json, 0)['url'] = 'http://www.python.org/';

    expect(() => LanguageProfile.fromJson(json), throwsFormatException);
  });

  test('rejects a profile with no official-site link', () {
    final json = _validJson();
    _link(json, 0)['kind'] = 'organization';

    expect(() => LanguageProfile.fromJson(json), throwsFormatException);
  });

  test('rejects an unknown link kind', () {
    final json = _validJson();
    _link(json, 1)['kind'] = 'blog';

    expect(() => LanguageProfile.fromJson(json), throwsFormatException);
  });

  test('rejects too few pros and too many cons', () {
    expect(
      () => LanguageProfile.fromJson(_validJson()..['pros'] = ['One', 'Two']),
      throwsFormatException,
    );
    expect(
      () => LanguageProfile.fromJson(
        _validJson()..['cons'] = ['1', '2', '3', '4', '5'],
      ),
      throwsFormatException,
    );
  });

  test('rejects an empty string in a list', () {
    expect(
      () => LanguageProfile.fromJson(_validJson()..['usedFor'] = ['A', '', 'C']),
      throwsFormatException,
    );
  });

  test('rejects schemaVersion 2', () {
    expect(
      () => LanguageProfile.fromJson(_validJson()..['schemaVersion'] = 2),
      throwsFormatException,
    );
  });
}
