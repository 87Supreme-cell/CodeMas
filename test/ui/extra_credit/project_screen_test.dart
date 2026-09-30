import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/lesson.dart';

import '../../testing/app.dart';
import '../../testing/fakes.dart';
import '../../testing/project_fixture.dart';
import '../../testing/tour_fakes.dart';

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openProject(
  WidgetTester tester, {
  FakeProjectRepository? projects,
  FakeLinkLauncher? links,
}) async {
  setScreenSize(tester, const Size(800, 1400));
  await tester.pumpWidget(testApp(projects: projects, links: links));
  await tester.pumpAndSettle();
  await startLearning(tester, CodeLanguage.dart);
  await _tap(tester, 'tab-extra-credit');
  await _tap(tester, 'project-card-sample-project');
}

void main() {
  testWidgets('shows the attribution and links to the original',
      (tester) async {
    final links = FakeLinkLauncher();
    await _openProject(tester, links: links);

    expect(find.text('Sample greeter'), findsOneWidget);
    expect(find.textContaining('MIT licence'), findsOneWidget);
    expect(find.textContaining('Copyright (c) 2026 Sample Author'),
        findsOneWidget);

    await _tap(tester, 'view-original');

    expect(links.opened, [sampleProject.originalUrl]);
  });

  testWidgets('lists the files and opens one in the viewer', (tester) async {
    await _openProject(tester);

    expect(find.byKey(const ValueKey('file-src/greet.py')), findsOneWidget);
    expect(find.textContaining('Written for this tour'), findsOneWidget);

    await _tap(tester, 'file-src/main.py');

    expect(find.byKey(const ValueKey('file-viewer')), findsOneWidget);
    expect(
        find.textContaining('for name in ["Ada", "Grace"]:'), findsOneWidget);
    expect(find.byKey(const ValueKey('written-for-tour')), findsNothing);
  });

  testWidgets('the driver opens labelled as written for this tour',
      (tester) async {
    await _openProject(tester);

    await _tap(tester, 'file-src/tour_run.py');

    expect(find.byKey(const ValueKey('written-for-tour')), findsOneWidget);
  });

  testWidgets("says when the files can't load, and Retry fetches them",
      (tester) async {
    final projects = FakeProjectRepository()..failFiles = true;
    await _openProject(tester, projects: projects);

    expect(find.text("Couldn't load this project. Check your connection."),
        findsOneWidget);

    projects.failFiles = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('file-src/greet.py')), findsOneWidget);
  });
}
