import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/data/repositories/lesson/lesson_repository.dart';
import 'package:reading_good_code/domain/models/app_config.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/quiz.dart';
import 'package:reading_good_code/domain/models/theme_choice.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/certificate/view_models/certificate_viewmodel.dart';
import 'package:reading_good_code/ui/certificate/widgets/certificate_screen.dart';
import 'package:reading_good_code/ui/core/links/link_launcher.dart';
import 'package:reading_good_code/ui/core/themes/app_theme.dart';
import 'package:reading_good_code/ui/core/ui/codey.dart';
import 'package:reading_good_code/utils/long_date.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';
import '../../testing/tour_fakes.dart';

const _premium = 'https://example.com/codemas-ai';
final _finishedAt = DateTime.utc(2026, 9, 30, 12);

Future<CertificateViewModel> _loaded({
  bool finished = true,
  String? premiumUrl,
  CodeLanguage? language = CodeLanguage.dart,
  LessonRepository? lessons,
}) async {
  final viewModel = CertificateViewModel(
    lessonRepository: lessons ?? FakeLessonRepository(),
    progressRepository: FakeProgressRepository()
      ..saved['sample'] = Progress(
        lessonId: 'sample',
        sectionsViewed: const {'sample.intro', 'sample.code'},
        quizBestScore: 2,
        quizAttempts: 1,
        completedAt: _finishedAt,
      ),
    projectRepository: FakeProjectRepository(),
    tourProgressRepository: FakeTourProgressRepository(records: {
      if (finished)
        'sample-project':
            const TourRecord(projectId: 'sample-project').finished(5),
    }),
    appConfigRepository:
        FakeAppConfigRepository(config: AppConfig(premiumUrl: premiumUrl)),
    language: language,
  );
  await Future<void>.delayed(Duration.zero);
  return viewModel;
}

Future<FakeLinkLauncher> _pump(
  WidgetTester tester,
  CertificateViewModel viewModel,
) async {
  final links = FakeLinkLauncher();
  await tester.pumpWidget(Provider<LinkLauncher>.value(
    value: links,
    child: MaterialApp(
      theme: AppTheme.build(ThemeChoice.fallback),
      home: CertificateScreen(viewModel: viewModel),
    ),
  ));
  await tester.pumpAndSettle();
  return links;
}

/// A catalogue with no lessons: the finish line is only the tours, which
/// save no date.
class _NoLessons implements LessonRepository {
  @override
  Future<Result<List<Lesson>>> getLessons() async => const Result.ok([]);

  @override
  Future<Result<Lesson>> getLesson(String lessonId) async =>
      Result.error(Exception('no lesson'));

  @override
  Future<Result<Quiz>> getQuiz(String quizId) async =>
      Result.error(Exception('no quiz'));
}

void main() {
  test('finished: the language, the date and no premium URL yet', () async {
    final viewModel = await _loaded();

    expect(viewModel.isFinished, isTrue);
    expect(viewModel.finishedAt, _finishedAt);
    expect(viewModel.title, 'You finished CodeMas in Dart');
    expect(viewModel.premiumUrl, isNull);
  });

  test('not finished, or no language: no certificate', () async {
    expect((await _loaded(finished: false)).isFinished, isFalse);
    final noLanguage = await _loaded(language: null);
    expect(noLanguage.isFinished, isFalse);
    expect(noLanguage.finishLine, isNull);
  });

  test('reads the premium URL from the app config', () async {
    expect((await _loaded(premiumUrl: _premium)).premiumUrl, _premium);
  });

  test('a premium URL that is not https is ignored', () async {
    expect((await _loaded(premiumUrl: 'http://example.com/ai')).premiumUrl,
        isNull);
    expect(
        (await _loaded(premiumUrl: 'javascript:alert(1)')).premiumUrl, isNull);
  });

  testWidgets('shows the celebrating CODEy, the language and the date',
      (tester) async {
    await _pump(tester, (await tester.runAsync(() => _loaded()))!);

    expect(find.text('You finished CodeMas in Dart'), findsOneWidget);
    expect(find.text('Finished on ${longDate(_finishedAt)}'), findsOneWidget);
    expect(
        tester.widget<Codey>(find.byType(Codey)).mood, CodeyMood.celebrating);
    expect(find.text('Get CodeMas AI'), findsNothing);
  });

  testWidgets('Get CodeMas AI opens the premium URL', (tester) async {
    final links = await _pump(
        tester, (await tester.runAsync(() => _loaded(premiumUrl: _premium)))!);

    await tester.tap(find.byKey(const ValueKey('get-codemas-ai')));
    await tester.pumpAndSettle();

    expect(links.opened, [_premium]);
  });

  testWidgets('before the finish line it says how far there is to go',
      (tester) async {
    await _pump(
        tester, (await tester.runAsync(() => _loaded(finished: false)))!);

    expect(find.text('Not at the finish line yet'), findsOneWidget);
    expect(find.text('1 of 2 steps to the finish'), findsOneWidget);
    expect(find.byKey(const ValueKey('certificate-title')), findsNothing);
  });

  testWidgets('a finish line with no lesson dates shows no date line',
      (tester) async {
    final viewModel =
        (await tester.runAsync(() => _loaded(lessons: _NoLessons())))!;
    expect(viewModel.isFinished, isTrue);
    expect(viewModel.finishedAt, isNull);

    await _pump(tester, viewModel);

    expect(find.text('You finished CodeMas in Dart'), findsOneWidget);
    expect(find.byKey(const ValueKey('certificate-date')), findsNothing);
  });

  testWidgets('a finish line still loading or failed to load is not finished',
      (tester) async {
    final viewModel = CertificateViewModel(
      lessonRepository: FakeLessonRepository(fail: true),
      progressRepository: FakeProgressRepository(),
      projectRepository: FakeProjectRepository(),
      tourProgressRepository: FakeTourProgressRepository(),
      appConfigRepository: FakeAppConfigRepository(),
      language: CodeLanguage.dart,
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await _pump(tester, viewModel);

    expect(viewModel.finishLine, isNull);
    expect(find.text('Not at the finish line yet'), findsOneWidget);
    expect(find.text('steps to the finish'), findsNothing);
    expect(
        find.byKey(const ValueKey('certificate-see-progress')), findsOneWidget);
  });
}
