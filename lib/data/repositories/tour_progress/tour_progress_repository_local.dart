import 'package:flutter/foundation.dart';

import '../../../domain/models/tour_record.dart';
import '../../../utils/result.dart';
import '../../services/tour_progress_service.dart';
import 'tour_progress_repository.dart';

class TourProgressRepositoryLocal implements TourProgressRepository {
  TourProgressRepositoryLocal({required TourProgressService service})
      : _service = service;

  final TourProgressService _service;

  @override
  Future<Result<TourRecord>> getRecord(String projectId) async {
    switch (_service.read(projectId)) {
      case Ok(:final value):
        return Result.ok(value);
      case Error(:final error):
        debugPrint('Unreadable tour record for $projectId, starting fresh: '
            '$error');
        return Result.ok(TourRecord.empty(projectId));
    }
  }

  @override
  Future<Result<void>> saveRecord(TourRecord record) => _service.write(record);

  @override
  Future<Result<Set<String>>> finishedProjectIds() async => Result.ok(
        Set.unmodifiable({
          for (final record in _service.readAll())
            if (record.isFinished) record.projectId,
        }),
      );
}
