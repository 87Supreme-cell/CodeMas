import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/lesson_list/view_models/lesson_list_viewmodel.dart';

import '../../testing/fakes.dart';

Future<LessonListViewModel> _loaded(CodeLanguage? focus) async {
  final viewModel = LessonListViewModel(
    lessonRepository: FakeLessonRepository(),
    progressRepository: FakeProgressRepository(),
    focus: focus,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  test('lists lessons that include the chosen language', () async {
    expect((await _loaded(CodeLanguage.python)).items, hasLength(1));
  });

  test('lists nothing for a language with no lessons yet', () async {
    expect((await _loaded(CodeLanguage.csharp)).items, isEmpty);
  });
}
