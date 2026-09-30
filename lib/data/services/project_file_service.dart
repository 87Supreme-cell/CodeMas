import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../utils/result.dart';

/// Long enough for a slow connection, short enough for Retry to be useful.
const Duration projectFetchTimeout = Duration(seconds: 20);

/// A project file could not be fetched.
class ProjectFileUnavailable implements Exception {
  const ProjectFileUnavailable(this.url, this.reason);

  final Uri url;
  final String reason;

  @override
  String toString() => 'Could not fetch $url: $reason';
}

/// Fetches project source files from jsDelivr's GitHub mirror, pinned to a
/// commit by the URL. Never throws: every failure is a
/// [ProjectFileUnavailable] error.
class ProjectFileService {
  ProjectFileService(this._client);

  final http.Client _client;

  Future<Result<String>> fetch(Uri url) async {
    try {
      final response = await _client.get(url).timeout(projectFetchTimeout);
      if (response.statusCode != 200) {
        return Result.error(
          ProjectFileUnavailable(url, 'HTTP ${response.statusCode}'),
        );
      }
      return Result.ok(utf8.decode(response.bodyBytes));
    } on TimeoutException {
      return Result.error(ProjectFileUnavailable(url, 'timed out'));
    } on FormatException {
      return Result.error(ProjectFileUnavailable(url, 'not UTF-8 text'));
    } on Exception catch (error) {
      return Result.error(ProjectFileUnavailable(url, '$error'));
    }
  }
}
