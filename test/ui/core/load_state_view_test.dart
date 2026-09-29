import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/ui/core/ui/load_state_view.dart';
import 'package:reading_good_code/utils/command.dart';
import 'package:reading_good_code/utils/result.dart';

void main() {
  late Completer<Result<void>> pending;
  late Command0<void> command;

  Future<void> pumpView(WidgetTester tester) => tester.pumpWidget(
        MaterialApp(
          home: LoadStateView(
            command: command,
            onRetry: () {},
            builder: (context) => const Text('Content'),
          ),
        ),
      );

  // Created inside each test, not in setUp: the widget test's fake clock
  // only drives futures made in its own zone.
  void startLoading() {
    pending = Completer();
    command = Command0(() => pending.future);
    unawaited(command.execute());
  }

  testWidgets('shows a spinner on the first load', (tester) async {
    startLoading();
    await pumpView(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete(const Result.ok(null));
    await tester.pumpAndSettle();
    expect(find.text('Content'), findsOneWidget);
  });

  // Returning to the landing page reloads it. Swapping the page for a
  // spinner meanwhile flashed the screen and lost the scroll position.
  testWidgets('keeps showing the content while it reloads', (tester) async {
    startLoading();
    await pumpView(tester);
    pending.complete(const Result.ok(null));
    await tester.pumpAndSettle();

    pending = Completer();
    unawaited(command.execute());
    await tester.pump();

    expect(find.text('Content'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    pending.complete(const Result.ok(null));
    await tester.pumpAndSettle();
    expect(find.text('Content'), findsOneWidget);
  });

  testWidgets('shows the error, with Retry, when a reload fails',
      (tester) async {
    startLoading();
    await pumpView(tester);
    pending.complete(const Result.ok(null));
    await tester.pumpAndSettle();

    pending = Completer();
    unawaited(command.execute());
    await tester.pump();
    pending.complete(Result.error(Exception('offline')));
    await tester.pumpAndSettle();

    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Content'), findsNothing);
  });

  // Each navigation builds a fresh view model, so the same LoadStateView
  // can be handed a new, still-running command. It must not show the new
  // view model's empty fields as if they were loaded.
  testWidgets('shows a spinner again when handed a new command',
      (tester) async {
    startLoading();
    await pumpView(tester);
    pending.complete(const Result.ok(null));
    await tester.pumpAndSettle();
    expect(find.text('Content'), findsOneWidget);

    startLoading();
    await pumpView(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Content'), findsNothing);
    pending.complete(const Result.ok(null));
    await tester.pumpAndSettle();
  });

  // A null onRetry means there is nothing useful a retry could do (e.g. the
  // lesson has no tutor session at all), so the button is hidden rather than
  // wired to a no-op.
  testWidgets('shows the message without Retry when onRetry is null',
      (tester) async {
    startLoading();
    await tester.pumpWidget(
      MaterialApp(
        home: LoadStateView(
          command: command,
          onRetry: null,
          errorMessage: 'No session here',
          builder: (context) => const Text('Content'),
        ),
      ),
    );
    pending.complete(Result.error(Exception('no session')));
    await tester.pumpAndSettle();

    expect(find.text('No session here'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });
}
