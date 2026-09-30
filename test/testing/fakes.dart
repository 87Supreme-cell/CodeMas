import 'dart:async';

import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository.dart';
import 'package:reading_good_code/data/repositories/ai_teacher/ai_teacher_repository.dart';
import 'package:reading_good_code/data/repositories/gguf/gguf_repository.dart';
import 'package:reading_good_code/data/repositories/language/language_repository.dart';
import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/data/repositories/library/library_repository.dart';
import 'package:reading_good_code/data/repositories/progress/progress_repository.dart';
import 'package:reading_good_code/data/repositories/session/session_repository.dart';
import 'package:reading_good_code/data/repositories/teacher/teacher_repository.dart';
import 'package:reading_good_code/data/repositories/theme/theme_repository.dart';
import 'package:reading_good_code/data/repositories/tutor_session/tutor_session_repository.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/domain/models/language_profile.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/library_guide.dart';
import 'package:reading_good_code/domain/models/planted_mistake.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/real_world_example.dart';
import 'package:reading_good_code/domain/models/recent_lessons.dart';
import 'package:reading_good_code/domain/models/resume_point.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';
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

/// A find-the-mistake lesson: a JSON round the parser catches and an HTML
/// round found in review. It borrows [sampleQuiz], so the quiz still loads.
const sampleRoundLesson = Lesson(
  id: 'spot',
  order: 5,
  title: 'Sample rounds',
  summary: 'A find-the-mistake lesson used only in tests.',
  quizId: 'sample',
  sections: [
    Section(
      id: 'spot.intro',
      kind: SectionKind.text,
      title: 'How rounds work',
      body: 'Each round hides one mistake. Tap the line it is on.',
    ),
    Section(
      id: 'spot.quotes',
      kind: SectionKind.findMistake,
      title: 'A settings file',
      body: 'This file will not load. Tap the line that breaks it.',
      code: CodeExample(
        language: CodeLanguage.json,
        variant: CodeVariant.bad,
        source: '{\n  \'name\': "Ada",\n  "age": 36\n}',
        expectedOutput: null,
        explanation: null,
        realWorld: RealWorldExample(
          setting: 'Game settings',
          scenario: 'A game ignores its settings file after a hand edit.',
          takeaway: 'JSON names and strings take double quotes.',
        ),
      ),
      mistake: PlantedMistake(
        line: 2,
        explanation: 'JSON only accepts double quotes around a name.',
        checkedBy: MistakeCheck.validator,
        fixed: '{\n  "name": "Ada",\n  "age": 36\n}',
        changedLines: [2],
        validatorMessage: 'Expecting property name enclosed in double quotes',
      ),
    ),
    Section(
      id: 'spot.button',
      kind: SectionKind.findMistake,
      title: 'A pay button',
      body: 'This page works with a mouse. Tap the line that fails a '
          'keyboard user.',
      code: CodeExample(
        language: CodeLanguage.html,
        variant: CodeVariant.bad,
        source: '<p>Your order is ready.</p>\n'
            '<div class="button" onclick="pay()">Pay now</div>',
        expectedOutput: null,
        explanation: null,
      ),
      mistake: PlantedMistake(
        line: 2,
        explanation: 'A div cannot be reached with the keyboard; a button '
            'can.',
        checkedBy: MistakeCheck.review,
        fixed: '<p>Your order is ready.</p>\n'
            '<button type="button" onclick="pay()">Pay now</button>',
        changedLines: [2],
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

/// Teacher notes for [sampleLesson] that pass `checkTeacherNotes`.
const sampleTeacherNotes = TeacherNotes(
  lessonId: 'sample',
  sections: [
    SectionHelp(
      sectionId: 'sample.intro',
      hints: [],
      walkthrough: [],
      mistakes: [],
      questions: [
        LearnerQuestion(
          question: 'Why read before running?',
          answer: 'Reading first tells you what to look for.',
        ),
        LearnerQuestion(
          question: 'How long does this take?',
          answer: 'A few minutes.',
        ),
      ],
    ),
    SectionHelp(
      sectionId: 'sample.code',
      hints: ['Look at what print is given.', 'print is given the text hi.'],
      walkthrough: [
        Walkthrough(
          lines: LineRange(1, 1),
          text: 'main calls print with the text hi.',
        ),
      ],
      mistakes: [
        Mistake(
          mistake: 'Expecting the quotes to print.',
          why: 'Quotes only mark where the text starts and ends.',
        ),
      ],
      questions: [
        LearnerQuestion(
          question: 'What is main?',
          answer: 'Where the program starts.',
        ),
        LearnerQuestion(
          question: 'What does => mean?',
          answer: 'The function returns this one expression.',
        ),
      ],
    ),
    SectionHelp(
      sectionId: 'sample.python',
      hints: ['Python needs no main here.', 'The one line prints hi.'],
      walkthrough: [
        Walkthrough(lines: LineRange(1, 1), text: 'print writes hi.'),
      ],
      mistakes: [],
      questions: [
        LearnerQuestion(
          question: 'Where is main?',
          answer: 'A Python script runs from the top.',
        ),
        LearnerQuestion(
          question: 'Why single quotes?',
          answer: 'Python accepts either kind.',
        ),
      ],
    ),
  ],
  quiz: [
    QuestionCoaching(questionId: 'q1', choices: [
      ChoiceCoaching(
        choiceId: 'b',
        tempting: 'Wrong sounds like it could be a trick.',
        reread: 'sample.code',
      ),
    ]),
    QuestionCoaching(questionId: 'q2', choices: [
      ChoiceCoaching(
        choiceId: 'a',
        tempting: 'The first choice is often right.',
        // Folded under the other languages for a Dart learner.
        reread: 'sample.python',
      ),
    ]),
  ],
  session: TutorSession(start: 'hello', steps: [
    SayStep(
      id: 'hello',
      text: 'Hi! Let us read this lesson together.',
      next: 'look-code',
    ),
    SayStep(
      id: 'look-code',
      text: 'Here is the Dart version. Read the line below.',
      next: 'predict',
      sectionId: 'sample.code',
      lines: LineRange(1, 1),
    ),
    AskStep(id: 'predict', text: 'What do you think it prints?', choices: [
      TutorChoice(
        text: 'It prints hi',
        correct: true,
        reaction: 'Yes, it prints the text it is given.',
        next: 'output',
      ),
      TutorChoice(
        text: 'It prints main',
        correct: false,
        reaction: 'Not quite: main is the name of the function.',
        next: 'predict-help',
      ),
    ]),
    SayStep(
      id: 'predict-help',
      text: 'main is where the program starts. '
          'The text inside print is what shows up.',
      next: 'output',
    ),
    SayStep(
      id: 'output',
      text: 'Here is what it really prints.',
      next: 'python',
      showOutput: 'sample.code',
    ),
    SayStep(
      id: 'python',
      text: 'Python says the same thing in one line.',
      next: 'compare',
      sectionId: 'sample.python',
    ),
    AskStep(
      id: 'compare',
      text: 'Do both versions print the same thing?',
      choices: [
        TutorChoice(
          text: 'Yes, both print hi',
          correct: true,
          reaction: 'Right: same idea, two languages.',
          next: 'recap',
        ),
        TutorChoice(
          text: 'No, only Dart prints',
          correct: false,
          reaction: 'Look again: Python prints too.',
          next: 'compare-retry',
        ),
      ],
    ),
    AskStep(
      id: 'compare-retry',
      text: 'Try once more: does the Python line print?',
      choices: [
        TutorChoice(
          text: 'Yes, it prints hi',
          correct: true,
          reaction: 'Exactly.',
          next: 'recap',
        ),
        TutorChoice(
          text: 'No',
          correct: false,
          reaction: 'print always writes its text out.',
          next: 'compare-help',
        ),
      ],
    ),
    SayStep(
      id: 'compare-help',
      text: 'print shows its text in every language here.',
      next: 'recap',
    ),
    SayStep(
      id: 'recap',
      text: 'You read a program and predicted its output. Nice work.',
      next: 'done',
    ),
    EndStep(
      id: 'done',
      text: 'That is the lesson. Try the quiz next.',
      openFocusedGood: true,
    ),
  ]),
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

const htmlProfile = LanguageProfile(
  language: CodeLanguage.html,
  name: 'HTML',
  tagline: 'The structure of every web page.',
  usedFor: ['Web pages', 'Emails', 'Documentation'],
  pros: ['Runs in every browser', 'Forgiving', 'Easy to start'],
  cons: ['Hides mistakes', 'Not a programming language', 'Old quirks'],
  links: [
    LanguageLink(
      label: 'HTML standard',
      url: 'https://html.spec.whatwg.org/',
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
  FakeLanguageRepository({
    this.fail = false,
    this.profiles = const [dartProfile, csharpProfile],
  });

  bool fail;

  /// Every profile served; pass [htmlProfile] too to start learning HTML.
  final List<LanguageProfile> profiles;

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

class FakeTeacherRepository implements TeacherRepository {
  FakeTeacherRepository({
    this.notes = const {'sample': sampleTeacherNotes},
  });

  /// Notes by lesson id; a lesson missing here has none yet.
  final Map<String, TeacherNotes> notes;

  @override
  Future<Result<TeacherNotes>> getNotes(String lessonId) async {
    final found = notes[lessonId];
    return found == null
        ? Result.error(TeacherNotesNotFound(lessonId))
        : Result.ok(found);
  }

  @override
  Future<TeacherNotes?> notesOrNull(String lessonId) async => notes[lessonId];
}

/// Finished tutor sessions in memory, by lesson id.
class FakeTutorSessionRepository implements TutorSessionRepository {
  FakeTutorSessionRepository({Set<String>? finished})
      : finished = finished ?? {};

  final Set<String> finished;
  bool failReads = false;
  bool failSaves = false;

  /// How many times [markFinished] was called.
  int marks = 0;

  @override
  Future<Result<Set<String>>> finishedLessonIds() async => failReads
      ? Result.error(Exception('load failed'))
      : Result.ok(Set.unmodifiable(finished));

  @override
  Future<Result<void>> markFinished(String lessonId) async {
    marks++;
    if (failSaves) return Result.error(Exception('save failed'));
    finished.add(lessonId);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> resetAll() async {
    finished.clear();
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

const sampleProvider = AiProvider(
  id: 'p1',
  presetId: ProviderPresetId.ollama,
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  model: 'llama3.2',
);

/// In-memory providers. Set [testResult] and [modelsResult] to script
/// Test connection and Fetch models.
class FakeAiProviderRepository implements AiProviderRepository {
  FakeAiProviderRepository({
    List<AiProvider> providers = const [],
    String? activeId,
    Map<String, String> keys = const {},
  })  : _providers = providers,
        _activeId = activeId ?? providers.firstOrNull?.id,
        _keys = keys;

  List<AiProvider> _providers;
  String? _activeId;
  Map<String, String> _keys;
  int _nextId = 100;

  Result<void> testResult = const Result.ok(null);
  Result<List<String>> modelsResult = const Result.ok(['model-a', 'model-b']);

  /// Scripts [save]; defaults to succeeding, like before this field existed.
  Result<void> saveResult = const Result.ok(null);

  /// The key each Test connection or Fetch models call was given.
  final List<String?> keysUsed = [];

  /// When set, Test connection, Fetch models and setActive wait for it.
  Completer<void>? holdRequests;

  Future<void> _held() async {
    if (holdRequests case final hold?) await hold.future;
  }

  @override
  List<AiProvider> get providers => _providers;

  @override
  AiProvider? get active =>
      _providers.where((p) => p.id == _activeId).firstOrNull;

  @override
  bool hasKey(String providerId) => _keys.containsKey(providerId);

  @override
  String? keyFor(String providerId) => _keys[providerId];

  @override
  String newId() => 'p${_nextId++}';

  @override
  Future<Result<void>> save(AiProvider provider, {String? key}) async {
    if (saveResult case Error()) return saveResult;
    final exists = _providers.any((p) => p.id == provider.id);
    _providers = exists
        ? [for (final p in _providers) p.id == provider.id ? provider : p]
        : [..._providers, provider];
    if (key != null && key.isNotEmpty) _keys = {..._keys, provider.id: key};
    _activeId ??= provider.id;
    return saveResult;
  }

  @override
  Future<Result<void>> remove(String providerId) async {
    _providers = [
      for (final p in _providers)
        if (p.id != providerId) p,
    ];
    await forgetKey(providerId);
    if (_activeId == providerId) _activeId = _providers.firstOrNull?.id;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> setActive(String providerId) async {
    await _held();
    _activeId = providerId;
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> forgetKey(String providerId) async {
    _keys = {
      for (final entry in _keys.entries)
        if (entry.key != providerId) entry.key: entry.value,
    };
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> testConnection(AiProvider provider,
      {String? key}) async {
    keysUsed.add(key);
    await _held();
    return testResult;
  }

  @override
  Future<Result<List<String>>> listModels(AiProvider provider,
      {String? key}) async {
    keysUsed.add(key);
    await _held();
    return modelsResult;
  }
}

/// Answers every question with [reply]. With [holdReply], each reply comes
/// from a fresh [held] controller instead, so a test can add events or
/// leave the reply open.
class FakeAiTeacherRepository implements AiTeacherRepository {
  FakeAiTeacherRepository({
    this.provider = sampleProvider,
    this.reply = const [
      ReplyText('Check for it first '),
      ReplyText('[[sample.code]].'),
    ],
  });

  AiProvider? provider;
  List<ReplyEvent> reply;
  bool holdReply = false;
  StreamController<ReplyEvent>? held;

  /// The turns sent with each question.
  final List<List<ChatTurn>> asked = [];

  @override
  AiProvider? get activeProvider => provider;

  /// When set, ground() waits for it before answering.
  Completer<void>? holdGround;

  /// When set, ground() throws it.
  Object? groundError;

  /// The context given to each ground() call.
  final List<AskContext> grounded = [];

  @override
  Future<Grounding> ground(AskContext context) async {
    grounded.add(context);
    if (holdGround case final hold?) await hold.future;
    if (groundError case final error?) throw error;
    return buildGrounding(context);
  }

  /// The context given to each groundTour() call.
  final List<TourAskContext> groundedTours = [];

  @override
  Future<Grounding> groundTour(TourAskContext context) async {
    groundedTours.add(context);
    if (holdGround case final hold?) await hold.future;
    if (groundError case final error?) throw error;
    return buildTourGrounding(context);
  }

  @override
  Stream<ReplyEvent> ask({
    required Grounding grounding,
    required List<ChatTurn> turns,
  }) {
    asked.add(turns);
    if (!holdReply) return Stream.fromIterable(reply);
    final controller = StreamController<ReplyEvent>();
    held = controller;
    return controller.stream;
  }
}

const sampleGgufFiles = [
  GgufFile(path: 'm-Q4_K_M.gguf', quant: 'Q4_K_M', sizeBytes: 2000000000),
  GgufFile(path: 'm-Q8_0.gguf', quant: 'Q8_0', sizeBytes: 9000000000),
];

class FakeGgufRepository implements GgufRepository {
  Result<List<GgufFile>> result = const Result.ok(sampleGgufFiles);
  final List<String> asked = [];

  @override
  Future<Result<List<GgufFile>>> filesIn(String repo) async {
    asked.add(repo);
    return result;
  }
}
