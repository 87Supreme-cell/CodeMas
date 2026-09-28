// Checks that every link in content/languages/ answers without an error.
// Run by hand: dart run tool/check_links.dart. It's not in CI, because an
// outside site being briefly down shouldn't fail the build.
import 'dart:convert';
import 'dart:io';

const Duration _timeout = Duration(seconds: 15);

Future<void> main() async {
  final client = HttpClient()..connectionTimeout = _timeout;
  var failures = 0;
  final files = Directory('content/languages')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'));

  for (final file in files) {
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    for (final link in (json['links']! as List).cast<Map<String, Object?>>()) {
      final url = link['url']! as String;
      try {
        final request = await client.getUrl(Uri.parse(url)).timeout(_timeout);
        request.headers
            .set(HttpHeaders.userAgentHeader, 'reading-good-code-link-check');
        final response = await request.close().timeout(_timeout);
        await response.drain<void>();
        if (response.statusCode >= 400) {
          failures++;
          stderr.writeln('FAIL ${response.statusCode} $url');
        } else {
          stdout.writeln('ok   ${response.statusCode} $url');
        }
      } on Exception catch (e) {
        failures++;
        stderr.writeln('FAIL $url: $e');
      }
    }
  }
  client.close();
  stdout.writeln('$failures failure(s)');
  exitCode = failures == 0 ? 0 : 1;
}
