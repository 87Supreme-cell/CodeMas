import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/lesson/view_models/lesson_viewmodel.dart';
import 'package:reading_good_code/ui/lesson/view_models/mistake_round.dart';

import '../../testing/fakes.dart';

final Section _quotes = sampleRoundLesson.sections[1];
final Section _button = sampleRoundLesson.sections[2];

Future<LessonViewModel> _loaded(FakeProgressRepository progress) async {
  final viewModel = LessonViewModel(
    lessonId: 'spot',
    lessonRepository: FakeLessonRepository(lesson: sampleRoundLesson),
    progressRepository: progress,
    sessionRepository: FakeSessionRepository(),
    teacherRepository: FakeTeacherRepository(),
    focus: CodeLanguage.json,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

void main() {
  group('MistakeRound', () {
    const round = MistakeRound(mistakeLine: 2);

    test('marks nothing before the first tap', () {
      expect(round.isLocked, isFalse);
      expect(round.markFor(1), LineMark.none);
      expect(round.markFor(2), LineMark.none);
    });

    test('a tap on the mistake finds it', () {
      final played = round.tap(2);

      expect(played.isLocked, isTrue);
      expect(played.isRight, isTrue);
      expect(played.markFor(2), LineMark.found);
      expect(played.markFor(1), LineMark.none);
    });

    test('a tap elsewhere marks the pick and the missed mistake', () {
      final played = round.tap(3);

      expect(played.isRight, isFalse);
      expect(played.markFor(3), LineMark.picked);
      expect(played.markFor(2), LineMark.missed);
      expect(played.markFor(1), LineMark.none);
    });

    test('the first tap locks the round', () {
      final played = round.tap(3).tap(2);

      expect(played.tappedLine, 3);
      expect(played.isRight, isFalse);
    });
  });

  group('LessonViewModel rounds', () {
    test('a round starts unplayed', () async {
      final viewModel = await _loaded(FakeProgressRepository());

      final round = viewModel.roundFor(_quotes);

      expect(round.mistakeLine, 2);
      expect(round.isLocked, isFalse);
    });

    test('tapping a line locks the round, notifies and records it as viewed',
        () async {
      final progress = FakeProgressRepository();
      final viewModel = await _loaded(progress);
      var notified = 0;
      viewModel.addListener(() => notified++);

      viewModel.tapLine(_quotes, 1);
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.roundFor(_quotes).tappedLine, 1);
      expect(viewModel.roundFor(_quotes).isRight, isFalse);
      expect(notified, greaterThanOrEqualTo(1));
      expect(progress.saved['spot']!.sectionsViewed, {'spot.quotes'});
    });

    test('a second tap on the same round is ignored', () async {
      final progress = FakeProgressRepository();
      final viewModel = await _loaded(progress);

      viewModel
        ..tapLine(_quotes, 2)
        ..tapLine(_quotes, 1);
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.roundFor(_quotes).tappedLine, 2);
      expect(viewModel.roundFor(_quotes).isRight, isTrue);
      expect(progress.saveCalls, 1);
    });

    test('each round keeps its own tap', () async {
      final viewModel = await _loaded(FakeProgressRepository());

      viewModel.tapLine(_quotes, 2);

      expect(viewModel.roundFor(_button).isLocked, isFalse);
    });

    test('rounds are never folded away or left out of the resume order',
        () async {
      final viewModel = await _loaded(FakeProgressRepository());

      expect(viewModel.otherLanguageSections, isEmpty);
      expect(
        [...viewModel.leadingSections, ...viewModel.trailingSections]
            .map((s) => s.id),
        ['spot.intro', 'spot.quotes', 'spot.button'],
      );
    });
  });
}
