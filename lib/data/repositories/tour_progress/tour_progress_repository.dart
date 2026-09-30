import '../../../domain/models/tour_record.dart';
import '../../../utils/result.dart';

/// The single source of truth for tour position, answers, best scores and
/// help budgets.
abstract class TourProgressRepository {
  /// The saved record for [projectId]: an empty one before the first
  /// start, or when the saved one can't be read (the next save replaces it).
  Future<Result<TourRecord>> getRecord(String projectId);

  Future<Result<void>> saveRecord(TourRecord record);

  /// Ids of the projects whose tour has been finished at least once.
  Future<Result<Set<String>>> finishedProjectIds();
}
