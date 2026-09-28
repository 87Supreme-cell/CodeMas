import 'package:flutter/foundation.dart';

import '../../../data/repositories/library/library_repository.dart';
import '../../../domain/models/lesson.dart';
import '../../../domain/models/library_guide.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class LibraryViewModel extends ChangeNotifier {
  LibraryViewModel({
    required LibraryRepository libraryRepository,
    this.focus,
  }) : _libraryRepository = libraryRepository {
    load = Command0(_load)..execute();
  }

  final LibraryRepository _libraryRepository;

  /// The chosen language; the library shows only its guides.
  final CodeLanguage? focus;

  late final Command0<void> load;

  List<LibraryGuide> _guides = const [];
  List<LibraryGuide> get guides => _guides;

  Future<Result<void>> _load() async {
    final language = focus;
    if (language == null) return const Result.ok(null);
    final result = await _libraryRepository.getGuides(language);
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _guides = value;
        notifyListeners();
        return const Result.ok(null);
    }
  }
}
