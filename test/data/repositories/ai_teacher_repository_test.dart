import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/ai_provider/ai_provider_repository_local.dart';
import 'package:reading_good_code/data/repositories/ai_teacher/ai_teacher_repository_local.dart';
import 'package:reading_good_code/data/services/ai/ai_provider_service.dart';
import 'package:reading_good_code/data/services/ai/chat_client_factory.dart';
import 'package:reading_good_code/domain/ai_teacher/grounding.dart';
import 'package:reading_good_code/domain/ai_teacher/tour_grounding.dart';
import 'package:reading_good_code/domain/models/ai_provider.dart';
import 'package:reading_good_code/domain/models/chat.dart';
import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../testing/fakes.dart';
import '../../testing/project_fixture.dart';

const _ollama = AiProvider(
  id: 'p1',
  presetId: ProviderPresetId.ollama,
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  model: 'llama3.2',
);

const _question = [ChatTurn(ChatRole.user, 'Why?')];

Future<(AiTeacherRepositoryLocal, AiProviderRepositoryLocal, List<String>)>
    _repositories() async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final systems = <String>[];
  final clients = ChatClientFactory(
    httpClient: MockClient.streaming((_, body) async {
      final json =
          jsonDecode(await body.bytesToString()) as Map<String, Object?>;
      final messages = json['messages']! as List<Object?>;
      systems
          .add((messages.first! as Map<String, Object?>)['content']! as String);
      return http.StreamedResponse(
        Stream.value(utf8.encode('data: {"choices":[{"delta":'
            '{"content":"Yes [[sample.code]]"}}]}\n\n')),
        200,
        headers: {'content-type': 'text/event-stream'},
      );
    }),
  );
  final providers = AiProviderRepositoryLocal(
    service: AiProviderService(prefs),
    clients: clients,
  );
  final teacher = AiTeacherRepositoryLocal(
    providers: providers,
    library: FakeLibraryRepository(),
    clients: clients,
  );
  return (teacher, providers, systems);
}

final _context = AskContext(
  lesson: sampleLesson,
  section: sampleLesson.sections[1],
  help: sampleTeacherNotes.helpFor('sample.code'),
  language: CodeLanguage.dart,
);

Matcher _failedWith(Matcher error) =>
    isA<ReplyFailed>().having((e) => e.error, 'error', error);

void main() {
  test('grounds with the language reading key', () async {
    final (teacher, _, _) = await _repositories();
    final grounding = await teacher.ground(_context);
    expect(grounding.citable.containsKey('dart-sample-guide.key'), isTrue);
  });

  test('with no provider set up, the reply is NotSetUp', () async {
    final (teacher, _, _) = await _repositories();
    final grounding = await teacher.ground(_context);
    final events =
        await teacher.ask(grounding: grounding, turns: _question).toList();
    expect(events.single, _failedWith(isA<NotSetUp>()));
  });

  test('asks the active provider with the grounding as the system prompt',
      () async {
    final (teacher, providers, systems) = await _repositories();
    await providers.save(_ollama);
    final grounding = await teacher.ground(_context);
    final events =
        await teacher.ask(grounding: grounding, turns: _question).toList();
    expect(events.whereType<ReplyText>().single.text, 'Yes [[sample.code]]');
    expect(systems.single, grounding.system);
    expect(teacher.activeProvider?.id, 'p1');
  });

  test('a key-only provider with no key is KeyMissing', () async {
    final (teacher, providers, _) = await _repositories();
    await providers.save(const AiProvider(
      id: 'p2',
      presetId: ProviderPresetId.groq,
      name: 'Groq',
      baseUrl: 'https://api.groq.com/openai/v1',
      model: 'm',
    ));
    final grounding = await teacher.ground(_context);
    final events =
        await teacher.ask(grounding: grounding, turns: _question).toList();
    expect(events.single, _failedWith(isA<KeyMissing>()));
  });

  test('grounds a tour question in the stop, not in a lesson', () async {
    final (teacher, _, _) = await _repositories();

    final grounding = await teacher.groundTour(TourAskContext(
      project: sampleProject,
      stop: sampleProject.tour[1],
      fileText: sampleGreetPy,
    ));

    expect(grounding.system, contains('[[sample-project.greet]]'));
    expect(grounding.system, contains('Give hints only'));
    expect(
        grounding.citable['sample-project.intro']!.projectId, 'sample-project');
  });
}
