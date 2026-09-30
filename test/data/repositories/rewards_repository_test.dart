import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/repositories/rewards/rewards_repository_local.dart';
import 'package:reading_good_code/data/services/rewards_service.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(RewardsRepositoryLocal, SharedPreferences)> _repositoryWith(
  Map<String, Object> values,
) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  return (RewardsRepositoryLocal(service: RewardsService(prefs)), prefs);
}

T _value<T>(Result<T> result) => (result as Ok<T>).value;

void main() {
  test('celebrations are on until switched off', () async {
    final (repository, prefs) = await _repositoryWith({});

    expect(_value(await repository.celebrationsOn()), isTrue);

    await repository.setCelebrationsOn(false);

    expect(_value(await repository.celebrationsOn()), isFalse);
    expect(prefs.getBool('settings.celebrations'), isFalse);
  });

  test('a stored switch that is not a bool reads as on', () async {
    final (repository, _) =
        await _repositoryWith({'settings.celebrations': 'off'});

    expect(_value(await repository.celebrationsOn()), isTrue);
  });

  test('no badge is celebrated at first', () async {
    final (repository, _) = await _repositoryWith({});

    expect(_value(await repository.celebratedBadgeIds()), <String>{});
  });

  test('saves each celebrated badge once, as a sorted JSON list', () async {
    final (repository, prefs) = await _repositoryWith({});

    await repository.markCelebrated({'halfway'});
    await repository.markCelebrated({'first-lesson', 'halfway'});

    expect(_value(await repository.celebratedBadgeIds()),
        {'first-lesson', 'halfway'});
    expect(prefs.getString('rewards.celebrated'), '["first-lesson","halfway"]');
  });

  test('an unreadable list reads as none, and the next save replaces it',
      () async {
    final (repository, _) =
        await _repositoryWith({'rewards.celebrated': 'not json'});

    expect(_value(await repository.celebratedBadgeIds()), <String>{});

    await repository.markCelebrated({'finished'});

    expect(_value(await repository.celebratedBadgeIds()), {'finished'});
  });

  test('a celebrated list of the wrong stored type reads as none, not a throw',
      () async {
    final (repository, _) = await _repositoryWith({'rewards.celebrated': 7});
    final service = RewardsService(await SharedPreferences.getInstance());

    expect(service.readCelebrated(), isA<Error<Set<String>>>());
    expect(_value(await repository.celebratedBadgeIds()), <String>{});

    await repository.markCelebrated({'halfway'});

    expect(_value(await repository.celebratedBadgeIds()), {'halfway'});
  });

  test('resetCelebrated forgets the badges and keeps the switch', () async {
    final (repository, prefs) = await _repositoryWith({
      'settings.celebrations': false,
      'rewards.celebrated': '["halfway"]',
    });

    final result = await repository.resetCelebrated();

    expect(result, isA<Ok<void>>());
    expect(_value(await repository.celebratedBadgeIds()), <String>{});
    expect(prefs.getBool('settings.celebrations'), isFalse);
  });
}
