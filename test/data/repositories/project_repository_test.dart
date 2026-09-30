import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/project/project_repository.dart';
import 'package:reading_good_code/data/repositories/project/project_repository_local.dart';
import 'package:reading_good_code/data/services/content_service.dart';
import 'package:reading_good_code/data/services/project_file_service.dart';
import 'package:reading_good_code/domain/models/project.dart';
import 'package:reading_good_code/utils/result.dart';

import '../../testing/map_bundle.dart';
import '../../testing/project_fixture.dart';

/// A repository over the fixture project, with jsDelivr played by
/// [respond]; every URL asked for lands in the returned list.
(ProjectRepositoryLocal, List<Uri>) _repository(
  Future<http.Response> Function(String path) respond,
) {
  final requested = <Uri>[];
  final client = MockClient((request) {
    requested.add(request.url);
    return respond(request.url.path.split('@$sampleCommit/').last);
  });
  final repository = ProjectRepositoryLocal(
    contentService: ContentService(MapBundle({
      'content/projects/sample-project.json': jsonEncode(sampleProjectJson()),
    })),
    fileService: ProjectFileService(client),
  );
  return (repository, requested);
}

Future<http.Response> _serveFixture(String path) async {
  final text = sampleProjectFiles[path];
  return text == null
      ? http.Response('not found', 404)
      : http.Response.bytes(utf8.encode(text), 200);
}

void main() {
  test('lists the bundled projects and finds one by id', () async {
    final (repository, requested) = _repository(_serveFixture);

    final all = await repository.getProjects();
    final one = await repository.getProject('sample-project');
    final missing = await repository.getProject('nope');

    expect((all as Ok<List<Project>>).value.single.id, 'sample-project');
    expect((one as Ok<Project>).value.title, 'Sample greeter');
    expect((missing as Error<Project>).error, isA<ProjectNotFound>());
    expect(requested, isEmpty, reason: 'nothing downloads until opened');
  });

  test('fetches each file at the pinned commit and adds the driver', () async {
    final (repository, requested) = _repository(_serveFixture);

    final result = await repository.getFiles(sampleProject);

    expect((result as Ok<Map<String, String>>).value, sampleProjectTexts);
    expect(requested, [
      sampleProject.fileUrl('src/greet.py'),
      sampleProject.fileUrl('src/main.py'),
    ]);
  });

  test('keeps the files for the session', () async {
    final (repository, requested) = _repository(_serveFixture);

    await repository.getFiles(sampleProject);
    await repository.getFiles(sampleProject);

    expect(requested, hasLength(2));
  });

  test('a failed fetch is an error and is tried again next time', () async {
    final (repository, requested) =
        _repository((_) async => http.Response('down', 503));

    final first = await repository.getFiles(sampleProject);
    await repository.getFiles(sampleProject);

    final error = (first as Error<Map<String, String>>).error;
    expect(error, isA<ProjectFileUnavailable>());
    expect('$error', contains('HTTP 503'));
    expect(requested, hasLength(4));
  });

  test('a network exception is an error, not a throw', () async {
    final (repository, _) =
        _repository((_) async => throw http.ClientException('offline'));

    final result = await repository.getFiles(sampleProject);

    expect((result as Error<Map<String, String>>).error,
        isA<ProjectFileUnavailable>());
  });
}
