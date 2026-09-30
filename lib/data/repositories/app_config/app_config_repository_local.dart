import 'package:flutter/foundation.dart';

import '../../../domain/models/app_config.dart';
import '../../../utils/result.dart';
import '../../services/content_service.dart';
import 'app_config_repository.dart';

class AppConfigRepositoryLocal implements AppConfigRepository {
  AppConfigRepositoryLocal({required ContentService contentService})
      : _contentService = contentService;

  final ContentService _contentService;

  @override
  Future<Result<AppConfig>> getConfig() async {
    switch (await _contentService.loadAppConfig()) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable app config, using none: $error');
        return const Result.ok(AppConfig.none);
    }
  }
}
