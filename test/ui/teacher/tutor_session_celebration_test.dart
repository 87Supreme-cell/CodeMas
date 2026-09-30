import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/ui/teacher/view_models/tutor_session_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';

/// Answers every question correctly until the end step.
void _walkToEnd(TutorSessionViewModel viewModel) {
  while (viewModel.currentStep is! EndStep) {
    switch (viewModel.currentStep!) {
      case SayStep():
        viewModel.continueOn();
      case AskStep(:final correctChoice):
        viewModel.choose(correctChoice);
      case EndStep():
        return;
    }
  }
}

void main() {
  test('reaching the end celebrates once per session run', () async {
    final sink = FakeCelebrationSink();
    final viewModel = TutorSessionViewModel(
      lessonId: 'sample',
      lessonRepository: FakeLessonRepository(),
      teacherRepository: FakeTeacherRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      focus: CodeLanguage.dart,
      celebrations: sink,
    );
    await Future<void>.delayed(Duration.zero);

    _walkToEnd(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(sink.calls, [
      (event: RewardEvent.tutorSessionFinished, language: CodeLanguage.dart),
    ]);

    viewModel.startOver();
    _walkToEnd(viewModel);
    await Future<void>.delayed(Duration.zero);

    expect(sink.calls, hasLength(1));
  });
}
