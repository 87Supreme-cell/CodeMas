import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/app_config/app_config_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/domain/models/app_config.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';

AppConfigRepositoryLocal _repositoryWith(AssetBundle bundle) =>
    AppConfigRepositoryLocal(contentService: ContentService(bundle));

Future<String?> _premiumUrl(AppConfigRepositoryLocal repository) async =>
    ((await repository.getConfig()) as Ok<AppConfig>).value.premiumUrl;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reads the premium URL', () async {
    final repository = _repositoryWith(MapBundle({
      'content/app.json':
          '{"schemaVersion": 1, "premiumUrl": "https://example.com/ai"}',
    }));

    expect(await _premiumUrl(repository), 'https://example.com/ai');
  });

  test('a missing file means no premium URL', () async {
    expect(await _premiumUrl(_repositoryWith(MapBundle({}))), isNull);
  });

  test('a malformed file means no premium URL', () async {
    final repository = _repositoryWith(MapBundle({
      'content/app.json': '{"schemaVersion": 1, "premiumUrl": 7}',
    }));

    expect(await _premiumUrl(repository), isNull);
  });

  test('the bundled file has no premium URL yet', () async {
    expect(await _premiumUrl(_repositoryWith(rootBundle)), isNull);
  });
}
