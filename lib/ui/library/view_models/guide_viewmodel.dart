import 'package:flutter/foundation.dart';

import '../../../data/repositories/library/library_repository.dart';
import '../../../domain/models/library_guide.dart';
import '../../../utils/command.dart';
import '../../../utils/result.dart';

class GuideViewModel extends ChangeNotifier {
  GuideViewModel({
    required this.guideId,
    required LibraryRepository libraryRepository,
  }) : _libraryRepository = libraryRepository {
    load = Command0(_load)..execute();
  }

  final String guideId;
  final LibraryRepository _libraryRepository;

  late final Command0<void> load;

  LibraryGuide? _guide;
  LibraryGuide? get guide => _guide;

  Future<Result<void>> _load() async {
    final result = await _libraryRepository.getGuide(guideId);
    switch (result) {
      case Error(:final error):
        return Result.error(error);
      case Ok(:final value):
        _guide = value;
        notifyListeners();
        return const Result.ok(null);
    }
  }
}
