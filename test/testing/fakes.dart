import 'package:reading_good_code/data/repositories/language/language_repository.dart';
import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/data/repositories/library/library_repository.dart';
import 'package:reading_good_code/data/repositories/progress/progress_repository.dart';
import 'package:reading_good_code/data/repositories/session/session_repository.dart';
import 'package:reading_good_code/data/repositories/theme/theme_repository.dart';
import 'package:reading_good_code/domain/models/language_profile.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/library_guide.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/real_world_example.dart';
import 'package:reading_good_code/domain/models/recent_lessons.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/ui/core/links/link_launcher.dart';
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
    Section(
      id: 'sample.python',
      kind: SectionKind.code,
      title: 'Python',
      body: 'The same in Python.',
      code: CodeExample(
        language: CodeLanguage.python,
        variant: CodeVariant.good,
        source: "print('hi')",
        expectedOutput: 'hi\n',
        explanation: 'It prints hi too.',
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
  FakeLessonRepository({this.fail = false, Lesson? lesson})
      : lesson = lesson ?? sampleLesson;

  bool fail;

  /// The lesson every call resolves to; defaults to [sampleLesson].
  final Lesson lesson;

  @override
  Future<Result<List<Lesson>>> getLessons() async =>
      fail ? Result.error(Exception('load failed')) : Result.ok([lesson]);

  @override
  Future<Result<Lesson>> getLesson(String lessonId) async =>
      fail || lessonId != lesson.id
          ? Result.error(Exception('no lesson'))
          : Result.ok(lesson);

  @override
  Future<Result<Quiz>> getQuiz(String quizId) async =>
      fail || quizId != sampleQuiz.id
          ? Result.error(Exception('no quiz'))
          : const Result.ok(sampleQuiz);
}

class FakeProgressRepository implements ProgressRepository {
  final Map<String, Progress> saved = {};
  bool failSaves = false;

  /// Throws instead of returning an `Error` result, to simulate a
  /// repository bug (e.g. an unguarded write) rather than a reported
  /// failure.
  bool throwOnSave = false;
  int saveCalls = 0;

  /// Makes [getProgress] fail, as if the stored record were unreadable.
  bool failReads = false;

  @override
  Future<Result<Progress>> getProgress(String lessonId) async => failReads
      ? Result.error(const FormatException('unreadable progress'))
      : Result.ok(saved[lessonId] ?? Progress.empty(lessonId));

  @override
  Future<Result<void>> saveProgress(Progress progress) async {
    saveCalls++;
    if (throwOnSave) throw Exception('save threw');
    if (failSaves) return Result.error(Exception('save failed'));
    saved[progress.lessonId] = progress;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> resetAll() async {
    saved.clear();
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

const dartProfile = LanguageProfile(
  language: CodeLanguage.dart,
  name: 'Dart',
  tagline: 'The language behind Flutter.',
  usedFor: ['Flutter apps', 'Web apps', 'Command-line tools'],
  pros: ['Null safety', 'Hot reload', 'One codebase'],
  cons: ['Mostly Flutter', 'Fewer jobs', 'Young ecosystem'],
  links: [
    LanguageLink(
      label: 'Dart',
      url: 'https://dart.dev/',
      kind: LinkKind.officialSite,
    ),
  ],
);

const csharpProfile = LanguageProfile(
  language: CodeLanguage.csharp,
  name: 'C#',
  tagline: "Microsoft's versatile language.",
  usedFor: ['Unity games', 'Web APIs', 'Windows apps'],
  pros: ['Modern', 'Great tooling', 'Cross-platform'],
  cons: ['Tied to .NET', 'Legacy Windows APIs', 'Big framework'],
  links: [
    LanguageLink(
      label: 'C# docs',
      url: 'https://learn.microsoft.com/en-us/dotnet/csharp/',
      kind: LinkKind.officialSite,
    ),
  ],
);

class FakeLanguageRepository implements LanguageRepository {
  FakeLanguageRepository({this.fail = false});

  bool fail;
  final List<LanguageProfile> profiles = const [dartProfile, csharpProfile];

  @override
  Future<Result<List<LanguageProfile>>> getLanguages() async =>
      fail ? Result.error(Exception('load failed')) : Result.ok(profiles);

  @override
  Future<Result<LanguageProfile>> getLanguage(CodeLanguage language) async {
    for (final profile in profiles) {
      if (!fail && profile.language == language) return Result.ok(profile);
    }
    return Result.error(LanguageNotFoundException(language.name));
  }
}

const sampleGuide = LibraryGuide(
  id: 'dart-sample-guide',
  language: CodeLanguage.dart,
  title: 'Sample guide',
  summary: 'A guide used only in tests.',
  sections: [
    Section(
      id: 'dart-sample-guide.key',
      kind: SectionKind.checklist,
      title: 'Key',
      body: 'Read these.',
      items: ['final is set once'],
    ),
  ],
);

class FakeLibraryRepository implements LibraryRepository {
  @override
  Future<Result<List<LibraryGuide>>> getGuides(CodeLanguage language) async =>
      Result.ok(
          language == sampleGuide.language ? const [sampleGuide] : const []);

  @override
  Future<Result<LibraryGuide>> getGuide(String guideId) async =>
      guideId == sampleGuide.id
          ? const Result.ok(sampleGuide)
          : Result.error(GuideNotFoundException(guideId));
}

class FakeSessionRepository implements SessionRepository {
  FakeSessionRepository({
    this.language,
    ResumePoint? resume,
    List<ResumePoint>? recent,
    this.loadDelay,
  }) : recent = recent ?? [if (resume != null) resume];

  CodeLanguage? language;

  /// Newest first, like the real list.
  List<ResumePoint> recent;

  /// Where the learner would resume: the newest entry.
  ResumePoint? get resume => recent.firstOrNull;

  bool failSaves = false;

  /// Makes [getRecent] fail, as if the stored list were unreadable.
  bool failRecentRead = false;

  /// Delays [getLanguage], as if the saved session took a while to load —
  /// e.g. to test the splash outlasting the session load. Null (the
  /// default) resolves immediately, like every existing test expects.
  Duration? loadDelay;

  @override
  Future<Result<CodeLanguage?>> getLanguage() async {
    if (loadDelay case final delay?) await Future<void>.delayed(delay);
    return Result.ok(language);
  }

  @override
  Future<Result<void>> saveLanguage(CodeLanguage language) async {
    if (failSaves) return Result.error(Exception('save failed'));
    this.language = language;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> clearLanguage() async {
    language = null;
    return const Result.ok(null);
  }

  @override
  Future<Result<List<ResumePoint>>> getRecent() async => failRecentRead
      ? Result.error(const FormatException('unreadable recent lessons'))
      : Result.ok(List.unmodifiable(recent));

  @override
  Future<Result<void>> saveResumePoint(ResumePoint point) async {
    if (failSaves) return Result.error(Exception('save failed'));
    recent = recentWith(recent, point);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> removeRecent(String lessonId) async {
    recent = recentWithout(recent, lessonId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> clearRecent() async {
    recent = const [];
    return const Result.ok(null);
  }
}

class FakeLinkLauncher implements LinkLauncher {
  final List<String> opened = [];
  bool succeed = true;

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return succeed;
  }
}
