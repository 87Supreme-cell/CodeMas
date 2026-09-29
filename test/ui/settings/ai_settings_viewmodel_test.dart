import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/settings/view_models/ai_settings_viewmodel.dart';

import '../../testing/fakes.dart';

void main() {
  AiSettingsViewModel viewModel(FakeAiProviderRepository providers) =>
      AiSettingsViewModel(providers: providers, gguf: FakeGgufRepository());

  test('disposing while a test runs does not throw', () async {
    final providers = FakeAiProviderRepository(providers: [sampleProvider])
      ..holdRequests = Completer();
    final settings = viewModel(providers);
    final testing = settings.test(sampleProvider);
    await pumpEventQueue();
    settings.dispose();
    providers.holdRequests!.complete();
    await testing;
  });

  test('disposing while a change saves does not throw', () async {
    final providers = FakeAiProviderRepository(providers: [sampleProvider])
      ..holdRequests = Completer();
    final settings = viewModel(providers);
    final saving = settings.setActive(sampleProvider.id);
    await pumpEventQueue();
    settings.dispose();
    providers.holdRequests!.complete();
    await saving;
  });
}
