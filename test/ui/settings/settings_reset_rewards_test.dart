import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/settings/view_models/settings_viewmodel.dart';

import '../../testing/fakes.dart';
import '../../testing/reward_fakes.dart';

SettingsViewModel _viewModel(FakeRewardsRepository rewards) =>
    SettingsViewModel(
      progressRepository: FakeProgressRepository(),
      sessionRepository: FakeSessionRepository(),
      tutorSessionRepository: FakeTutorSessionRepository(),
      aiProviderRepository: FakeAiProviderRepository(),
      ggufRepository: FakeGgufRepository(),
      rewardsRepository: rewards,
    );

void main() {
  test('reset forgets the celebrated badges and keeps the switch', () async {
    final rewards =
        FakeRewardsRepository(isOn: false, celebrated: {'first-lesson'});
    final viewModel = _viewModel(rewards);

    await viewModel.resetProgress.execute();

    expect(viewModel.resetProgress.completed, isTrue);
    expect(rewards.celebrated, isEmpty);
    expect(rewards.isOn, isFalse);
  });

  test('a failed reset of the celebrated badges is reported', () async {
    final rewards = FakeRewardsRepository()..failSaves = true;
    final viewModel = _viewModel(rewards);

    await viewModel.resetProgress.execute();

    expect(viewModel.resetProgress.error, isTrue);
    expect(rewards.resets, 1);
  });
}
