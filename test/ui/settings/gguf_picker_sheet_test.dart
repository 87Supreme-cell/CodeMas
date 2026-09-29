import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/ui/settings/view_models/gguf_picker_viewmodel.dart';
import 'package:reading_good_code/ui/settings/widgets/gguf_picker_sheet.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/fakes.dart';

// The sheet disposes its view model, so tests don't.
Future<void> _pump(WidgetTester tester, GgufPickerViewModel viewModel) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(body: GgufPickerSheet(viewModel: viewModel)),
    ));

Future<void> _load(WidgetTester tester, String repo) async {
  await tester.enterText(find.byKey(const ValueKey('gguf-repo')), repo);
  await tester.tap(find.byKey(const ValueKey('gguf-load')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('load a repo, choose a runtime, see the command, save',
      (tester) async {
    final providers = FakeAiProviderRepository();
    await _pump(tester,
        GgufPickerViewModel(gguf: FakeGgufRepository(), providers: providers));
    await _load(tester, 'o/m');

    expect(find.text('Good start'), findsOneWidget);
    expect(find.text('Needs a strong machine'), findsOneWidget);
    expect(find.text('ollama pull hf.co/o/m:Q4_K_M'), findsOneWidget);

    await tester.tap(find.text('llama.cpp'));
    await tester.pumpAndSettle();
    expect(
        find.text('llama-server -hf o/m:Q4_K_M --port 8080'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('gguf-save')));
    await tester.tap(find.byKey(const ValueKey('gguf-save')));
    await tester.pumpAndSettle();
    expect(providers.providers.single.baseUrl, 'http://localhost:8080/v1');
  });

  testWidgets('a missing repo shows a message', (tester) async {
    final gguf = FakeGgufRepository()
      ..result = const Result.error(GgufRepoNotFound('o/m'));
    await _pump(tester,
        GgufPickerViewModel(gguf: gguf, providers: FakeAiProviderRepository()));
    await _load(tester, 'o/m');
    // The key is on the Text widget itself (not a wrapping container), and
    // find.textContaining only matches Text widgets, not the RichText a
    // Text renders internally — so read the widget's data directly rather
    // than searching for a descendant Text.
    final errorText =
        tester.widget<Text>(find.byKey(const ValueKey('gguf-error')));
    expect(errorText.data, contains('No Hugging Face repo'));
  });

  testWidgets('a failed save shows why', (tester) async {
    final providers = FakeAiProviderRepository()
      ..saveResult = Result.error(Exception('disk full'));
    await _pump(tester,
        GgufPickerViewModel(gguf: FakeGgufRepository(), providers: providers));
    await _load(tester, 'o/m');

    await tester.ensureVisible(find.byKey(const ValueKey('gguf-save')));
    await tester.tap(find.byKey(const ValueKey('gguf-save')));
    await tester.pumpAndSettle();

    expect(providers.providers, isEmpty);
    final errorText =
        tester.widget<Text>(find.byKey(const ValueKey('gguf-save-error')));
    expect(errorText.data, "Couldn't save. Please try again.");
  });

  testWidgets('a save refused as invalid shows the reason', (tester) async {
    final providers = FakeAiProviderRepository()
      ..saveResult = const Result.error(FormatException('Bad name'));
    await _pump(tester,
        GgufPickerViewModel(gguf: FakeGgufRepository(), providers: providers));
    await _load(tester, 'o/m');

    await tester.ensureVisible(find.byKey(const ValueKey('gguf-save')));
    await tester.tap(find.byKey(const ValueKey('gguf-save')));
    await tester.pumpAndSettle();

    final errorText =
        tester.widget<Text>(find.byKey(const ValueKey('gguf-save-error')));
    expect(errorText.data, "Couldn't save: Bad name");
  });

  testWidgets('file tiles are keyed by path; the chosen one is selected',
      (tester) async {
    await _pump(
        tester,
        GgufPickerViewModel(
            gguf: FakeGgufRepository(), providers: FakeAiProviderRepository()));
    await _load(tester, 'o/m');

    final recommended = find.byKey(const ValueKey('gguf-file-m-Q4_K_M.gguf'));
    final large = find.byKey(const ValueKey('gguf-file-m-Q8_0.gguf'));
    expect(tester.getSemantics(recommended), isSemantics(isSelected: true));
    expect(tester.getSemantics(large), isSemantics(isSelected: false));

    await tester.tap(large);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(large), isSemantics(isSelected: true));
    expect(find.text('ollama pull hf.co/o/m:Q8_0'), findsOneWidget);
  });
}
