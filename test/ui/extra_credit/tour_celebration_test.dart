import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/tour_viewmodel.dart';

import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

Future<(TourViewModel, FakeCelebrationSink)> _tour(
  FakeTourProgressRepository tours,
) async {
  final sink = FakeCelebrationSink();
  final viewModel = TourViewModel(
    projectId: 'sample-project',
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: tours,
    clock: () => DateTime.utc(2026, 9, 30, 12),
    celebrations: sink,
    language: CodeLanguage.python,
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return (viewModel, sink);
}

void main() {
  test('finishing a tour the first time celebrates it', () async {
    final (viewModel, sink) = await _tour(FakeTourProgressRepository());

    await viewModel.finish();

    expect(sink.calls, [
      (event: RewardEvent.tourCompleted, language: CodeLanguage.python),
    ]);
  });

  test('finishing it again only checks for new badges', () async {
    final (viewModel, sink) = await _tour(FakeTourProgressRepository(records: {
      'sample-project':
          const TourRecord(projectId: 'sample-project').finished(3),
    }));

    await viewModel.finish();

    expect(sink.calls, [(event: null, language: CodeLanguage.python)]);
  });
}
