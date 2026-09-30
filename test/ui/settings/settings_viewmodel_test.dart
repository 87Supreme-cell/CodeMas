import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/ui/settings/view_models/settings_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  test(
      'reset clears progress, the recent lessons and finished tutor '
      'sessions, nothing else', () async {
    final progress = FakeProgressRepository()
      ..saved['sample'] = const Progress.empty('sample');
    final session = FakeSessionRepository(
      resume: ResumePoint(
        lessonId: 'sample',
        sectionId: 'sample.intro',
        updatedAt: DateTime.utc(2026),
      ),
    );
    final tutorSessions = FakeTutorSessionRepository(finished: {'sample'});
    final viewModel = SettingsViewModel(
      progressRepository: progress,
      sessionRepository: session,
      tutorSessionRepository: tutorSessions,
      aiProviderRepository: FakeAiProviderRepository(),
      ggufRepository: FakeGgufRepository(),
    );

    await viewModel.resetProgress.execute();

    expect(viewModel.resetProgress.completed, isTrue);
    expect(progress.saved, isEmpty);
    expect(session.resume, isNull);
    expect(tutorSessions.finished, isEmpty);
  });
}
