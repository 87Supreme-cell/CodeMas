import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/project_viewmodel.dart';

import '../../testing/tour_fakes.dart';

Future<ProjectViewModel> _loaded({
  String projectId = 'sample-project',
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
}) async {
  final viewModel = ProjectViewModel(
    projectId: projectId,
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('loads the project, then fetches its files', () async {
    final projects = FakeProjectRepository();
    final viewModel = await _loaded(projects: projects);

    expect(viewModel.project.title, 'Sample greeter');
    expect(viewModel.loadFiles.completed, isTrue);
    expect(projects.fileLoads, 1);
    expect(viewModel.lineCount('src/main.py'), 4);
    expect(viewModel.maxScore, 9);
    expect(viewModel.tourAction, TourAction.start);
    expect(viewModel.tourLabel, 'Start tour');
  });

  test('a tour in progress offers to continue at its stop', () async {
    final viewModel = await _loaded(
      tours: FakeTourProgressRepository(records: {
        'sample-project': const TourRecord(
          projectId: 'sample-project',
          attempt: TourAttempt(stopIndex: 2),
        ),
      }),
    );

    expect(viewModel.tourAction, TourAction.resume);
    expect(viewModel.tourLabel, 'Continue tour (stop 3 of 6)');
  });

  test('a finished tour offers a retake; reloadRecord picks up changes',
      () async {
    final tours = FakeTourProgressRepository();
    final viewModel = await _loaded(tours: tours);
    tours.records['sample-project'] =
        const TourRecord(projectId: 'sample-project').finished(6);

    await viewModel.reloadRecord();

    expect(viewModel.tourAction, TourAction.retake);
    expect(viewModel.tourLabel, 'Take the tour again');
    expect(viewModel.record.bestScore, 6);
  });

  test('files that fail to load are an error of their own, with a retry',
      () async {
    final projects = FakeProjectRepository()..failFiles = true;
    final viewModel = await _loaded(projects: projects);

    expect(viewModel.load.completed, isTrue);
    expect(viewModel.loadFiles.error, isTrue);

    projects.failFiles = false;
    await viewModel.loadFiles.execute();
    expect(viewModel.files.keys, contains('src/tour_run.py'));
  });

  test('an unknown project fails to load', () async {
    final viewModel = await _loaded(projectId: 'nope');
    expect(viewModel.load.error, isTrue);
  });
}
