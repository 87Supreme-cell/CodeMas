// Checks content/app.json against docs/contract.md ("App config").
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/app_config.dart';

void main() {
  test('content/app.json has exactly the app config shape', () {
    final json = jsonDecode(File('content/app.json').readAsStringSync())
        as Map<String, Object?>;

    expect(json.keys.toSet(), {'schemaVersion', 'premiumUrl'});
    final config = AppConfig.fromJson(json);
    final raw = json['premiumUrl'];
    expect(raw == null || config.premiumUrl == raw, isTrue,
        reason: 'premiumUrl must be null or an absolute https URL');
  });

  test('content/app.json is listed in pubspec.yaml', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('- content/app.json'));
  });
}
