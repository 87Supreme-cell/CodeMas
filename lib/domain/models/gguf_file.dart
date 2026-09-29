/// A file in a Hugging Face repo, as listed by its API.
typedef RepoFile = ({String path, int size});

const int _bytesPerGib = 1024 * 1024 * 1024;

/// One downloadable GGUF model: a single file, or the parts of a split one.
class GgufFile {
  const GgufFile({
    required this.path,
    required this.quant,
    required this.sizeBytes,
    this.parts = 1,
  });

  /// Files over this need a strong machine.
  static const int largeBytes = 8 * _bytesPerGib;

  final String path;

  /// The quantisation tag runtimes use, e.g. `Q4_K_M`.
  final String quant;
  final int sizeBytes;
  final int parts;

  /// A good first choice: small, and close to the full model's quality.
  bool get isRecommended => quant == 'Q4_K_M';

  bool get isLarge => sizeBytes > largeBytes;

  String get sizeLabel => '${(sizeBytes / _bytesPerGib).toStringAsFixed(1)} GB';
}

final RegExp _splitPart =
    RegExp(r'-\d{5}-of-\d{5}\.gguf$', caseSensitive: false);
final RegExp _quantTag = RegExp(
  r'[-._]((?:IQ|Q)\d[A-Z0-9_]*|BF16|F16|F32)$',
  caseSensitive: false,
);

/// Quant tags that are safe to use in shell commands (no spaces, quotes, or
/// shell metacharacters that could allow injection).
final RegExp _safeQuant = RegExp(r'^[A-Za-z0-9._-]+$');

/// The GGUF models in [files], split parts grouped, vision projectors
/// (`mmproj`) skipped, smallest first. Files with unsafe quant tags
/// (e.g., containing shell metacharacters) are skipped to prevent command
/// injection when the user copies the command into a terminal.
List<GgufFile> ggufFilesFrom(List<RepoFile> files) {
  final groups = <String, List<RepoFile>>{};
  for (final file in files) {
    final lower = file.path.toLowerCase();
    if (!lower.endsWith('.gguf') || lower.contains('mmproj')) continue;
    final base = file.path.replaceFirst(_splitPart, '.gguf');
    groups[base] = [...?groups[base], file];
  }
  final models = [
    for (final MapEntry(key: base, value: parts) in groups.entries)
      if (_safeQuant.hasMatch(quantOf(base)))
        GgufFile(
          path: base,
          quant: quantOf(base),
          sizeBytes: parts.fold(0, (total, part) => total + part.size),
          parts: parts.length,
        ),
  ]..sort((a, b) => a.sizeBytes.compareTo(b.sizeBytes));
  return List.unmodifiable(models);
}

/// The quant tag in a GGUF file name, upper-cased, or the bare name when
/// it has none.
String quantOf(String path) {
  final name = path
      .split('/')
      .last
      .replaceFirst(RegExp(r'\.gguf$', caseSensitive: false), '');
  final match = _quantTag.firstMatch(name);
  return match == null ? name : match[1]!.toUpperCase();
}

/// Hugging Face repo ids: `owner/name`. Each part starts with a letter,
/// digit, `_` or `-`, so `..` can't sneak in.
final RegExp ggufRepoPattern = RegExp(r'^[\w-][\w.-]*/[\w-][\w.-]*$');

/// The local programs that can serve a GGUF file.
enum GgufRuntime { ollama, llamaCpp }

String ggufCommand(GgufRuntime runtime, String repo, String quant) =>
    switch (runtime) {
      GgufRuntime.ollama => 'ollama pull hf.co/$repo:$quant',
      GgufRuntime.llamaCpp => 'llama-server -hf $repo:$quant --port 8080',
    };

String ggufBaseUrl(GgufRuntime runtime) => switch (runtime) {
      GgufRuntime.ollama => 'http://localhost:11434/v1',
      GgufRuntime.llamaCpp => 'http://localhost:8080/v1',
    };

/// The model name to request. llama-server serves one model and ignores
/// the name, so any label works there.
String ggufModelName(GgufRuntime runtime, String repo, String quant) =>
    switch (runtime) {
      GgufRuntime.ollama => 'hf.co/$repo:$quant',
      GgufRuntime.llamaCpp => '$repo:$quant',
    };

class GgufRepoNotFound implements Exception {
  const GgufRepoNotFound(this.repo);

  final String repo;

  @override
  String toString() => 'No Hugging Face repo "$repo"';
}

class GgufNoFiles implements Exception {
  const GgufNoFiles(this.repo);

  final String repo;

  @override
  String toString() => 'No GGUF files in "$repo"';
}

class GgufUnreachable implements Exception {
  const GgufUnreachable(this.detail);

  final String detail;

  @override
  String toString() => "Couldn't reach Hugging Face: $detail";
}
