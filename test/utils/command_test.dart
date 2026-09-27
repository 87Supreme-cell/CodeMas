import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/utils/command.dart';
import 'package:reading_good_code/utils/result.dart';

void main() {
  group('Command0', () {
    test('reports running while the action is in flight, then completed',
        () async {
      final gate = Completer<Result<int>>();
      final command = Command0<int>(() => gate.future);

      final future = command.execute();
      expect(command.running, isTrue);

      gate.complete(const Result.ok(1));
      await future;

      expect(command.running, isFalse);
      expect(command.completed, isTrue);
      expect((command.result! as Ok<int>).value, 1);
    });

    test('reports error when the action returns an error result', () async {
      final command = Command0<int>(
        () async => Result.error(Exception('boom')),
      );

      await command.execute();

      expect(command.error, isTrue);
      expect(command.completed, isFalse);
    });

    test('ignores a second call while the first is running', () async {
      var calls = 0;
      final gate = Completer<Result<int>>();
      final command = Command0<int>(() {
        calls++;
        return gate.future;
      });

      final first = command.execute();
      await command.execute();
      gate.complete(const Result.ok(1));
      await first;

      expect(calls, 1);
    });
  });

  group('Command1', () {
    test('passes its argument to the action', () async {
      final command = Command1<String, int>(
        (value) async => Result.ok('got $value'),
      );

      await command.execute(7);

      expect((command.result! as Ok<String>).value, 'got 7');
    });
  });
}
