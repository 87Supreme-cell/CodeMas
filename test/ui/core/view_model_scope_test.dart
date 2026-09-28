import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:reading_good_code/routing/router.dart';

void main() {
  // go_router keys a page by its route pattern ('item/:id'), so going from
  // one item straight to another reuses the page. The view model must
  // follow the item, or the screen shows (and saves to) the old one.
  testWidgets('a new item on the same route gets a new view model',
      (tester) async {
    final created = <String>[];
    final router = GoRouter(
      initialLocation: '/item/a',
      routes: [
        GoRoute(
          path: '/item/:id',
          builder: (context, state) => scopedScreen(
            state,
            create: (context) {
              final id = state.pathParameters['id']!;
              created.add(id);
              return id;
            },
            builder: (context, id) => Text('Item $id'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('Item a'), findsOneWidget);

    router.go('/item/b');
    await tester.pumpAndSettle();

    expect(find.text('Item b'), findsOneWidget);
    expect(created, ['a', 'b']);
  });
}
