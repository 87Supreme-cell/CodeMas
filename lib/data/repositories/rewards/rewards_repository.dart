import '../../../utils/result.dart';

/// The single source of truth for the Celebrations switch and which badges
/// have already been celebrated. The badges themselves are never stored:
/// they are counted from progress each time.
abstract class RewardsRepository {
  /// Whether celebrations show; on until the learner switches them off.
  Future<Result<bool>> celebrationsOn();

  Future<Result<void>> setCelebrationsOn(bool on);

  /// Ids of the badges already celebrated; none when the saved list can't
  /// be read (the next save replaces it).
  Future<Result<Set<String>>> celebratedBadgeIds();

  /// Adds [badgeIds] to the celebrated set.
  Future<Result<void>> markCelebrated(Set<String> badgeIds);

  /// Forgets every celebrated badge; the switch stays.
  Future<Result<void>> resetCelebrated();
}
