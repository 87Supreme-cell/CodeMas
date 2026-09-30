import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/extra_credit/view_models/extra_credit_viewmodel.dart';

import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';

Future<ExtraCreditViewModel> _loaded({
  FakeProjectRepository? projects,
  FakeTourProgressRepository? tours,
  CodeLanguage? focus,
}) async {
  final viewModel = ExtraCreditViewModel(
    projectRepository: projects ?? FakeProjectRepository(),
    tourProgressRepository: tours ?? FakeTourProgressRepository(),
    focus: focus,
  );
  addTearDown(viewModel.dispose);
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('one card per project, with its best score and file count', () async {
    final viewModel = await _loaded(
      tours: FakeTourProgressRepository(records: {
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(7),
      }),
    );

    final card = viewModel.cards.single;
    expect(card.project.id, 'sample-project');
    expect(card.record.bestScore, 7);
    expect(card.maxScore, 9);
    expect(card.fileCount, 3);
  });

  test("the chosen language's projects come first", () async {
    final viewModel = await _loaded(
      projects: FakeProjectRepository(projects: [
        sampleProjectVariant(id: 'a-python', title: 'A'),
        sampleProjectVariant(id: 'b-sql', language: 'sql', title: 'B'),
      ]),
      focus: CodeLanguage.sql,
    );

    expect(viewModel.cards.map((c) => c.project.id), ['b-sql', 'a-python']);
  });

  test('a failed load is an error the screen can retry', () async {
    final projects = FakeProjectRepository()..failProjects = true;
    final viewModel = await _loaded(projects: projects);

    expect(viewModel.load.error, isTrue);

    projects.failProjects = false;
    await viewModel.load.execute();
    expect(viewModel.cards, hasLength(1));
  });
}
