import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reading_good_code/data/repositories/gguf/gguf_repository_remote.dart';
import 'package:reading_good_code/data/services/ai/hugging_face_gguf_service.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';
import 'package:reading_good_code/utils/result.dart';

GgufRepositoryRemote _repository(MockClient mock) =>
    GgufRepositoryRemote(service: HuggingFaceGgufService(mock));

void main() {
  test('lists GGUF files using LFS sizes', () async {
    late Uri asked;
    final repository = _repository(MockClient((request) async {
      asked = request.url;
      return http.Response(
        '[{"type":"directory","path":"sub"},'
        '{"type":"file","path":"m-Q4_K_M.gguf","size":134,'
        '"lfs":{"size":2000}},'
        '{"type":"file","path":"README.md","size":5}]',
        200,
      );
    }));
    final result = await repository.filesIn('owner/model-GGUF');
    expect(asked.toString(),
        'https://huggingface.co/api/models/owner/model-GGUF/tree/main?recursive=true');
    final files = (result as Ok<List<GgufFile>>).value;
    expect(files.single.quant, 'Q4_K_M');
    expect(files.single.sizeBytes, 2000);
  });

  test('a bad repo id fails without a request', () async {
    var requests = 0;
    final repository = _repository(MockClient((_) async {
      requests++;
      return http.Response('[]', 200);
    }));
    final result = await repository.filesIn('not a repo');
    expect((result as Error<List<GgufFile>>).error, isA<GgufRepoNotFound>());
    expect(requests, 0);
  });

  test('a missing or gated repo is GgufRepoNotFound', () async {
    final repository =
        _repository(MockClient((_) async => http.Response('{}', 404)));
    final result = await repository.filesIn('owner/missing');
    expect((result as Error<List<GgufFile>>).error, isA<GgufRepoNotFound>());
  });

  test('a repo with no GGUF files is GgufNoFiles', () async {
    final repository = _repository(MockClient((_) async => http.Response(
        '[{"type":"file","path":"model.safetensors","size":9}]', 200)));
    final result = await repository.filesIn('owner/model');
    expect((result as Error<List<GgufFile>>).error, isA<GgufNoFiles>());
  });

  test('a network failure is GgufUnreachable', () async {
    final repository = _repository(
        MockClient((_) async => throw http.ClientException('offline')));
    final result = await repository.filesIn('owner/model');
    expect((result as Error<List<GgufFile>>).error, isA<GgufUnreachable>());
  });
}
