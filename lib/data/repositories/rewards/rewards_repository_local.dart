import 'package:flutter/foundation.dart';

import '../../../utils/result.dart';
import '../../services/rewards_service.dart';
import 'rewards_repository.dart';

class RewardsRepositoryLocal implements RewardsRepository {
  RewardsRepositoryLocal({required RewardsService service})
      : _service = service;

  final RewardsService _service;

  @override
  Future<Result<bool>> celebrationsOn() async =>
      Result.ok(_service.readCelebrations());

  @override
  Future<Result<void>> setCelebrationsOn(bool on) =>
      _service.writeCelebrations(on);

  @override
  Future<Result<Set<String>>> celebratedBadgeIds() async {
    switch (_service.readCelebrated()) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable celebrated badges, starting fresh: $error');
        return Result.ok(Set.unmodifiable(<String>{}));
    }
  }

  /// An unreadable stored set is replaced rather than kept failing.
  @override
  Future<Result<void>> markCelebrated(Set<String> badgeIds) async {
    final current = switch (_service.readCelebrated()) {
      Ok(:final value) => value,
      Error() => const <String>{},
    };
    if (current.containsAll(badgeIds)) return const Result.ok(null);
    return _service.writeCelebrated({...current, ...badgeIds});
  }

  @override
  Future<Result<void>> resetCelebrated() => _service.clearCelebrated();
}
