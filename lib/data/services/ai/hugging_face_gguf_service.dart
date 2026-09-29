import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../domain/models/gguf_file.dart';
import '../../../utils/result.dart';

const Duration _timeout = Duration(seconds: 20);

/// Reads a repo's file list from the public Hugging Face API.
class HuggingFaceGgufService {
  HuggingFaceGgufService(this._client);

  final http.Client _client;

  Future<Result<List<RepoFile>>> listFiles(String repo) async {
    final uri = Uri.https(
      'huggingface.co',
      '/api/models/$repo/tree/main',
      {'recursive': 'true'},
    );
    try {
      final response = await _client.get(uri).timeout(_timeout);
      if (response.statusCode == 401 || response.statusCode == 404) {
        return Result.error(GgufRepoNotFound(repo));
      }
      if (response.statusCode != 200) {
        return Result.error(GgufUnreachable('HTTP ${response.statusCode}'));
      }
      final json = jsonDecode(response.body);
      if (json is! List<Object?>) {
        return const Result.error(GgufUnreachable('an unexpected reply'));
      }
      return Result.ok(List.unmodifiable([
        for (final entry in json)
          if (entry case {'type': 'file', 'path': final String path})
            (path: path, size: _size(entry)),
      ]));
    } on TimeoutException {
      return const Result.error(GgufUnreachable('timed out'));
    } on http.ClientException catch (error) {
      return Result.error(GgufUnreachable(error.message));
    } on FormatException {
      return const Result.error(GgufUnreachable('an unexpected reply'));
    }
  }

  /// Large files are stored with LFS; their real size is under `lfs`.
  static int _size(Map<Object?, Object?> entry) => switch (entry) {
        {'lfs': {'size': final int size}} => size,
        {'size': final int size} => size,
        _ => 0,
      };
}
