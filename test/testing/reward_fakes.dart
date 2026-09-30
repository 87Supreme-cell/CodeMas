import 'package:reading_good_code/data/repositories/app_config/app_config_repository.dart';
import 'package:reading_good_code/data/repositories/rewards/rewards_repository.dart';
import 'package:reading_good_code/domain/models/app_config.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/progress.dart';
import 'package:reading_good_code/domain/models/tour_record.dart';
import 'package:reading_good_code/ui/core/celebrations/celebration.dart';
import 'package:reading_good_code/utils/result.dart';

/// The Celebrations switch and the celebrated badge ids, in memory.
class FakeRewardsRepository implements RewardsRepository {
  FakeRewardsRepository({this.isOn = true, Set<String>? celebrated})
      : celebrated = celebrated ?? {};

  bool isOn;
  final Set<String> celebrated;
  bool failSaves = false;

  /// How many times [resetCelebrated] was called.
  int resets = 0;

  @override
  Future<Result<bool>> celebrationsOn() async => Result.ok(isOn);

  @override
  Future<Result<void>> setCelebrationsOn(bool on) async {
    if (failSaves) return Result.error(Exception('save failed'));
    isOn = on;
    return const Result.ok(null);
  }

  @override
  Future<Result<Set<String>>> celebratedBadgeIds() async =>
      Result.ok(Set.unmodifiable(celebrated));

  @override
  Future<Result<void>> markCelebrated(Set<String> badgeIds) async {
    if (failSaves) return Result.error(Exception('save failed'));
    celebrated.addAll(badgeIds);
    return const Result.ok(null);
  }

  @override
  Future<Result<void>> resetCelebrated() async {
    resets++;
    if (failSaves) return Result.error(Exception('save failed'));
    celebrated.clear();
    return const Result.ok(null);
  }
}

/// Shared sample: [lessonId] completed, with a quiz best of [quizScore].
Progress completedProgress(String lessonId, {int quizScore = 5}) =>
    Progress.empty(lessonId)
        .withQuizAttempt(quizScore)
        .markCompleted(DateTime.utc(2026, 9, 30));

/// Shared sample: the tour of [projectId] finished with [score].
TourRecord finishedTourRecord(String projectId, {int score = 5}) =>
    TourRecord(projectId: projectId).finished(score);

/// Serves [config]; set it to give the certificate a premium URL.
class FakeAppConfigRepository implements AppConfigRepository {
  FakeAppConfigRepository({this.config = AppConfig.none});

  AppConfig config;

  @override
  Future<Result<AppConfig>> getConfig() async => Result.ok(config);
}

typedef CelebrateCall = ({RewardEvent? event, CodeLanguage? language});

/// Records every celebrate call.
class FakeCelebrationSink implements CelebrationSink {
  final List<CelebrateCall> calls = [];

  @override
  Future<void> celebrate({RewardEvent? event, CodeLanguage? language}) async {
    calls.add((event: event, language: language));
  }
}
