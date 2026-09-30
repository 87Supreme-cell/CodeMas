import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/data/services/tutor_session_service.dart';
import 'package:reading_good_code/utils/result.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<TutorSessionService> _serviceWith(Map<String, Object> values) async {
  SharedPreferences.setMockInitialValues(values);
  return TutorSessionService(await SharedPreferences.getInstance());
}

void main() {
  test('no session has been finished before the first one', () async {
    final service = await _serviceWith({});

    final result = service.read();

    expect((result as Ok<Set<String>>).value, <String>{});
  });

  test('reads back the lessons it marked, each once', () async {
    final service = await _serviceWith({});

    await service.markFinished('naming');
    await service.markFinished('missing-values');
    await service.markFinished('naming');
    final result = service.read();

    expect((result as Ok<Set<String>>).value, {'naming', 'missing-values'});
  });

  test('returns an error, not a crash, for corrupted stored data', () async {
    final notJson = await _serviceWith({'tutor.finished': '{not json'});
    expect(notJson.read(), isA<Error<Set<String>>>());

    final notAList = await _serviceWith({'tutor.finished': '{"a": 1}'});
    expect(notAList.read(), isA<Error<Set<String>>>());

    final notStrings = await _serviceWith({'tutor.finished': '["a", 1]'});
    expect(notStrings.read(), isA<Error<Set<String>>>());
  });

  test('marking over an unreadable value starts a fresh set', () async {
    final service = await _serviceWith({'tutor.finished': '{not json'});

    await service.markFinished('naming');

    expect((service.read() as Ok<Set<String>>).value, {'naming'});
  });

  test('clear removes the finished sessions but nothing else', () async {
    final service = await _serviceWith({
      'tutor.finished': '["naming"]',
      'progress.naming': '{}',
      'tour.p': '{}',
    });

    final result = await service.clear();

    expect(result, isA<Ok<void>>());
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'progress.naming', 'tour.p'});
  });
}
