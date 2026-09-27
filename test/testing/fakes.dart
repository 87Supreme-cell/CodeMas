import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/data/repositories/progress/progress_repository.dart';
import 'package:reading_good_code/data/repositories/theme/theme_repository.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/real_world_example.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/utils/result.dart';

const sampleLesson = Lesson(
  id: 'sample',
  order: 1,
  title: 'Sample lesson',
  summary: 'A lesson used only in tests.',
  quizId: 'sample',
  sections: [
    Section(
      id: 'sample.intro',
      kind: SectionKind.text,
      title: 'Intro',
      body: 'First paragraph.\n\nSecond paragraph.',
    ),
    Section(
      id: 'sample.code',
      kind: SectionKind.code,
      title: 'Some code',
      body: 'Predict the output.',
      code: CodeExample(
        language: CodeLanguage.dart,
        variant: CodeVariant.good,
        source: "void main() => print('hi');",
        expectedOutput: 'hi\n',
        explanation: 'It prints hi.',
        realWorld: RealWorldExample(
          setting: 'Coffee shop app',
          scenario: 'The order screen greets you.',
          takeaway: 'Print is how you check what a program does.',
        ),
      ),
    ),
  ],
);

const sampleQuiz = Quiz(
  id: 'sample',
  lessonId: 'sample',
  questions: [
    Question(
      id: 'q1',
      prompt: 'First?',
      choices: [Choice(id: 'a', text: 'Right'), Choice(id: 'b', text: 'Wrong')],
      correctChoiceId: 'a',
      explanation: 'A is right.',
      realWorld: RealWorldExample(
        setting: 'Airline check-in',
        scenario: 'Picking the right seat on the first try.',
        takeaway: 'Right answers save a second trip.',
      ),
    ),
    Question(
      id: 'q2',
      prompt: 'Second?',
      choices: [Choice(id: 'a', text: 'Wrong'), Choice(id: 'b', text: 'Right')],
      correctChoiceId: 'b',
      explanation: 'B is right.',
    ),
  ],
);

class FakeLessonRepository implements LessonRepository {
  FakeLessonRepository({this.fail = false});

  bool fail;

  @override
  Future<Result<List<Lesson>>> getLessons() async => fail
      ? Result.error(Exception('load failed'))
      : const Result.ok([sampleLesson]);

  @override
  Future<Result<Lesson>> getLesson(String lessonId) async =>
      fail || lessonId != sampleLesson.id
          ? Result.error(Exception('no lesson'))
          : const Result.ok(sampleLesson);

  @override
  Future<Result<Quiz>> getQuiz(String quizId) async =>
      fail || quizId != sampleQuiz.id
          ? Result.error(Exception('no quiz'))
          : const Result.ok(sampleQuiz);
}

class FakeProgressRepository implements ProgressRepository {
  final Map<String, Progress> saved = {};
  bool failSaves = false;

  @override
  Future<Result<Progress>> getProgress(String lessonId) async =>
      Result.ok(saved[lessonId] ?? Progress.empty(lessonId));

  @override
  Future<Result<void>> saveProgress(Progress progress) async {
    if (failSaves) return Result.error(Exception('save failed'));
    saved[progress.lessonId] = progress;
    return const Result.ok(null);
  }
}

class FakeThemeRepository implements ThemeRepository {
  FakeThemeRepository({this.saved = ThemeChoice.fallback});

  ThemeChoice saved;
  bool failSaves = false;

  @override
  Future<Result<ThemeChoice>> getTheme() async => Result.ok(saved);

  @override
  Future<Result<void>> saveTheme(ThemeChoice choice) async {
    if (failSaves) return Result.error(Exception('save failed'));
    saved = choice;
    return const Result.ok(null);
  }
}
