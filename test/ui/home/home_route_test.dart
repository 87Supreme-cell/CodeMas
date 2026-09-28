// Guards against rebuilding HomeViewModel (and restarting its load) every
// time the session notifies while the home page is still mounted, e.g.
// because a language was chosen on the profile page above it.
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/ui/core/view_models/session_viewmodel.dart';
import 'package:reading_good_code/ui/home/widgets/home_screen.dart';

import '../../testing/app.dart';

void main() {
  testWidgets(
      'keeps the same HomeViewModel when the session notifies again',
      (tester) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    HomeScreen homeScreen() =>
        tester.widget<HomeScreen>(find.byType(HomeScreen));
    final viewModelBefore = homeScreen().viewModel;

    final session =
        tester.element(find.byType(HomeScreen)).read<SessionViewModel>();
    await session.choose(CodeLanguage.dart);
    await tester.pumpAndSettle();

    expect(homeScreen().viewModel, same(viewModelBefore));
  });
}
