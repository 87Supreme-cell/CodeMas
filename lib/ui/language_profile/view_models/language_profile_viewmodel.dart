import 'package:flutter/foundation.dart';

import '../../../data/repositories/language/language_repository.dart';
import '../../../domain/models/language_profile.dart';
import '../../../domain/models/lesson.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class LanguageProfileViewModel extends ChangeNotifier {
  LanguageProfileViewModel({
    required this.languageId,
    required LanguageRepository languageRepository,
  }) : _languageRepository = languageRepository {
    load = Command0(_load)..execute();
  }

  /// The language id from the route, which may not be a real language.
  final String languageId;
  final LanguageRepository _languageRepository;

  late final Command0<void> load;

  LanguageProfile? _profile;
  LanguageProfile? get profile => _profile;

  Future<Result<void>> _load() async {
    final language = CodeLanguage.values.asNameMap()[languageId];
    if (language == null) {
      return Result.error(LanguageNotFoundException(languageId));
    }
    final result = await _languageRepository.getLanguage(language);
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _profile = value;
        notifyListeners();
        return const Result.ok(null);
    }
  }
}
