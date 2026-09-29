import 'package:flutter_test/flutter_test.dart';
import 'package:reading_good_code/domain/models/gguf_file.dart';

const _gib = 1024 * 1024 * 1024;

void main() {
  test('reads quants from common file names', () {
    expect(quantOf('Llama-3.2-3B-Instruct-Q4_K_M.gguf'), 'Q4_K_M');
    expect(quantOf('sub/model.IQ3_XS.gguf'), 'IQ3_XS');
    expect(quantOf('model-f16.gguf'), 'F16');
    expect(quantOf('weird.gguf'), 'weird');
  });

  test('groups split files, skips projectors and other files, sorts by size',
      () {
    final files = ggufFilesFrom([
      (path: 'README.md', size: 10),
      (path: 'm-Q8_0-00001-of-00002.gguf', size: 5 * _gib),
      (path: 'm-Q8_0-00002-of-00002.gguf', size: 4 * _gib),
      (path: 'm-Q4_K_M.gguf', size: 2 * _gib),
      (path: 'mmproj-m-f16.gguf', size: 1 * _gib),
    ]);
    expect(files.map((f) => (f.quant, f.parts)), [('Q4_K_M', 1), ('Q8_0', 2)]);
    expect(files.last.sizeBytes, 9 * _gib);
    expect(files.first.isRecommended, isTrue);
    expect(files.last.isLarge, isTrue);
    expect(files.first.sizeLabel, '2.0 GB');
  });

  test('builds the runtime commands and connection details', () {
    const repo = 'bartowski/Llama-3.2-3B-Instruct-GGUF';
    expect(ggufCommand(GgufRuntime.ollama, repo, 'Q4_K_M'),
        'ollama pull hf.co/$repo:Q4_K_M');
    expect(ggufCommand(GgufRuntime.llamaCpp, repo, 'Q4_K_M'),
        'llama-server -hf $repo:Q4_K_M --port 8080');
    expect(ggufModelName(GgufRuntime.ollama, repo, 'Q4_K_M'),
        'hf.co/$repo:Q4_K_M');
    expect(ggufBaseUrl(GgufRuntime.ollama), 'http://localhost:11434/v1');
    expect(ggufBaseUrl(GgufRuntime.llamaCpp), 'http://localhost:8080/v1');
  });

  test('repo ids look like owner/name', () {
    expect(ggufRepoPattern.hasMatch('bartowski/Llama-3.2-3B-Instruct-GGUF'),
        isTrue);
    expect(ggufRepoPattern.hasMatch('no-slash'), isFalse);
    expect(ggufRepoPattern.hasMatch('a/b/c'), isFalse);
    expect(ggufRepoPattern.hasMatch('../x'), isFalse);
  });

  test('skips files with unsafe quant tags to prevent shell injection', () {
    final files = ggufFilesFrom([
      (path: 'evil; rm -rf ~.gguf', size: 1),
      (path: r'x$(id).gguf', size: 1),
      (path: 'ok-Q4_K_M.gguf', size: 2),
    ]);
    expect(files.length, 1);
    expect(files.single.quant, 'Q4_K_M');
  });
}
