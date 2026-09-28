import 'package:flutter/foundation.dart';

import '../../../data/repositories/language/language_repository.dart';
import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class ResourcesViewModel extends ChangeNotifier {
  ResourcesViewModel({
    required LanguageRepository languageRepository,
    this.focus,
  }) : _languageRepository = languageRepository {
    load = Command0(_load)..execute();
  }

  final LanguageRepository _languageRepository;

  /// The chosen language, listed first.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<LanguageProfile> _profiles = const [];
  List<LanguageProfile> get profiles => _profiles;

  Future<Result<void>> _load() async {
    final result = await _languageRepository.getLanguages();
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _profiles = List.unmodifiable([
          ...value.where((p) => p.language == focus),
          ...value.where((p) => p.language != focus),
        ]);
        notifyListeners();
        return const Result.ok(null);
    }
  }
}
