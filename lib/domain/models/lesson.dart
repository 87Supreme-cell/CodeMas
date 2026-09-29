import 'json_fields.dart';
import 'planted_mistake.dart';
import 'real_world_example.dart';
import 'schema_version.dart';

enum SectionKind { text, checklist, code, findMistake }

/// Languages a code example can be written in, in the order the home page
/// lists them. Stored and read by [name], so renaming one breaks content.
enum CodeLanguage {
  python('Python'),
  typescript('TypeScript'),
  java('Java'),
  csharp('C#', sinceVersion: 3),
  swift('Swift'),
  dart('Dart'),
  rust('Rust'),
  sql('SQL'),
  html('HTML', sinceVersion: 3),
  json('JSON', sinceVersion: 3);

  const CodeLanguage(this.label, {this.sinceVersion = 1});

  /// How people write the name, e.g. "C#".
  final String label;

  /// The first content schemaVersion that may use this language.
  final int sinceVersion;
}

enum CodeVariant { bad, good }

/// The only languages a `findMistake` round's snippet may be written in.
const Set<CodeLanguage> findMistakeLanguages = {
  CodeLanguage.html,
  CodeLanguage.json,
};

// The keys a `findMistake` section and its `code` may have; any other key is
// rejected, so a misplaced `expectedOutput` fails instead of being ignored.
const Set<String> _findMistakeKeys = {
  'id',
  'kind',
  'title',
  'body',
  'code',
  'mistake',
};
const Set<String> _roundCodeKeys = {
  'language',
  'variant',
  'source',
  'realWorld',
};

/// One lesson, as described in `docs/contract.md`.
class Lesson {
  const Lesson({
    required this.id,
    required this.order,
    required this.title,
    required this.summary,
    required this.sections,
    required this.quizId,
  });

  factory Lesson.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    final version = fields.schemaVersion(
      oldest: oldestSchemaVersion,
      newest: newestSchemaVersion,
    );
    final id = fields.string('id');
    return Lesson(
      id: id,
      order: fields.integer('order', min: 1),
      title: fields.string('title'),
      summary: fields.string('summary'),
      sections: List.unmodifiable(
        fields.objects('sections').map(
            (s) => Section.fromFields(s, ownerId: id, schemaVersion: version)),
      ),
      quizId: fields.string('quizId'),
    );
  }

  final String id;
  final int order;
  final String title;
  final String summary;
  final List<Section> sections;
  final String quizId;

  /// Every language this lesson has code in.
  Set<CodeLanguage> get languages => {
        for (final section in sections)
          if (section.code case final code?) code.language,
      };

  /// The sections a learner focused on [focus] works through: all of them
  /// except good versions in other languages, which the lesson screen folds
  /// away. With no focus, every section.
  List<Section> sectionsFor(CodeLanguage? focus) => [
        for (final section in sections)
          if (!section.isOtherLanguageExample(focus)) section,
      ];

  /// Good versions in languages other than [focus], in lesson order.
  List<Section> otherLanguageSections(CodeLanguage? focus) => [
        for (final section in sections)
          if (section.isOtherLanguageExample(focus)) section,
      ];
}

class Section {
  const Section({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    this.items,
    this.code,
    this.mistake,
  });

  /// Reads one section of a lesson or library guide. Its id must start with
  /// "[ownerId]." so ids stay unique and citable across all content.
  factory Section.fromFields(
    JsonFields fields, {
    required String ownerId,
    required int schemaVersion,
  }) {
    final id = fields.string('id');
    if (!id.startsWith('$ownerId.')) {
      throw FormatException('Section id must start with "$ownerId."', id);
    }
    final kind = fields.oneOf('kind', SectionKind.values);
    if (kind == SectionKind.findMistake) {
      return Section._findMistake(fields, id: id, schemaVersion: schemaVersion);
    }
    final items = fields.optionalStrings('items');
    final code = fields.optionalObject('code');

    final needsItems = kind == SectionKind.checklist;
    if (needsItems != (items != null && items.isNotEmpty)) {
      throw FormatException(
        '"items" must be non-empty for checklists and absent otherwise',
        id,
      );
    }
    if ((kind == SectionKind.code) != (code != null)) {
      throw FormatException(
        '"code" must be present for code sections and absent otherwise',
        id,
      );
    }

    return Section(
      id: id,
      kind: kind,
      title: fields.string('title'),
      body: fields.string('body'),
      items: items,
      code: code == null ? null : CodeExample._fromFields(code, schemaVersion),
    );
  }

  /// A find-the-mistake round: a bad snippet in html or json with one
  /// planted mistake (schemaVersion 5 and later).
  factory Section._findMistake(
    JsonFields fields, {
    required String id,
    required int schemaVersion,
  }) {
    if (schemaVersion < findMistakeSinceVersion) {
      throw FormatException(
        '"findMistake" sections need schemaVersion $findMistakeSinceVersion '
        'or later',
        id,
      );
    }
    fields.onlyKeys(_findMistakeKeys);
    final code = CodeExample._fromRoundFields(
      fields.object('code'),
      schemaVersion,
    );
    return Section(
      id: id,
      kind: SectionKind.findMistake,
      title: fields.string('title'),
      body: fields.string('body'),
      code: code,
      mistake: PlantedMistake.fromFields(
        fields.object('mistake'),
        snippet: code.source,
      ),
    );
  }

  final String id;
  final SectionKind kind;
  final String title;
  final String body;
  final List<String>? items;

  /// The example for code sections, or the snippet for `findMistake` ones.
  final CodeExample? code;

  /// The planted mistake; present exactly on `findMistake` sections.
  final PlantedMistake? mistake;

  /// Whether this is a good version in a language other than [focus]. Bad
  /// versions never count: the contrast is the point of the lesson.
  bool isOtherLanguageExample(CodeLanguage? focus) {
    final code = this.code;
    return focus != null &&
        code != null &&
        code.variant == CodeVariant.good &&
        code.language != focus;
  }
}

class CodeExample {
  const CodeExample({
    required this.language,
    required this.variant,
    required this.source,
    required this.expectedOutput,
    required this.explanation,
    this.realWorld,
  });

  factory CodeExample._fromFields(JsonFields fields, int schemaVersion) {
    final language = _language(fields, schemaVersion);
    return CodeExample(
      language: language,
      variant: fields.oneOf('variant', CodeVariant.values),
      source: fields.string('source'),
      expectedOutput: fields.optionalString('expectedOutput'),
      explanation: fields.string('explanation'),
      realWorld: RealWorldExample.optionalFrom(
        fields,
        schemaVersion: schemaVersion,
      ),
    );
  }

  /// A `findMistake` round's snippet: always the bad variant in html or
  /// json, with no output or explanation (the mistake explains itself).
  factory CodeExample._fromRoundFields(JsonFields fields, int schemaVersion) {
    fields.onlyKeys(_roundCodeKeys);
    final language = _language(fields, schemaVersion);
    if (!findMistakeLanguages.contains(language)) {
      throw FormatException(
        'A findMistake snippet must be html or json',
        language.name,
      );
    }
    if (fields.oneOf('variant', CodeVariant.values) != CodeVariant.bad) {
      throw const FormatException('A findMistake snippet must be "bad"');
    }
    return CodeExample(
      language: language,
      variant: CodeVariant.bad,
      source: fields.string('source'),
      expectedOutput: null,
      explanation: null,
      realWorld: RealWorldExample.optionalFrom(
        fields,
        schemaVersion: schemaVersion,
      ),
    );
  }

  final CodeLanguage language;
  final CodeVariant variant;
  final String source;

  /// Exact stdout, verified in CI. `null` when the snippet is a fragment.
  final String? expectedOutput;

  /// Why the code is bad or good. `null` only for a `findMistake` round's
  /// snippet, which its `mistake` explains instead.
  final String? explanation;

  /// Shown after the reveal, when the lesson has one.
  final RealWorldExample? realWorld;
}

CodeLanguage _language(JsonFields fields, int schemaVersion) {
  final language = fields.oneOf('language', CodeLanguage.values);
  if (schemaVersion < language.sinceVersion) {
    throw FormatException(
      '"${language.name}" needs schemaVersion ${language.sinceVersion} '
      'or later',
      schemaVersion,
    );
  }
  return language;
}
