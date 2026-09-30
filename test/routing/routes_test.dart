import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/routing/routes.dart';

void main() {
  group('Routes.lesson', () {
    test('with neither a section nor a jump marker', () {
      expect(Routes.lesson('l1'), '/learn/lesson/l1');
    });

    test('with a section but no jump marker', () {
      expect(
        Routes.lesson('l1', sectionId: 's1'),
        '/learn/lesson/l1?section=s1',
      );
    });

    test('with a section and a jump marker', () {
      expect(
        Routes.lesson('l1', sectionId: 's1', jump: 7),
        '/learn/lesson/l1?section=s1&jump=7',
      );
    });
  });

  test('Routes.newJump returns a different marker on every call', () {
    final first = Routes.newJump();
    final second = Routes.newJump();

    expect(second, isNot(equals(first)));
  });

  test('Extra credit project and tour paths', () {
    expect(Routes.project('p1'), '/extra-credit/project/p1');
    expect(Routes.tour('p1'), '/extra-credit/project/p1/tour');
  });
}
