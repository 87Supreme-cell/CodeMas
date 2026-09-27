import 'json_fields.dart';
import 'real_world_example.dart';
import 'schema_version.dart';

enum SectionKind { text, checklist, code }

enum CodeLanguage { dart, python, swift, java, rust, typescript, sql }

enum CodeVariant { bad, good }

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
        fields
            .objects('sections')
            .map((s) => Section._fromFields(s, id, version)),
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
}

class Section {
  const Section({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    this.items,
    this.code,
  });

  factory Section._fromFields(
    JsonFields fields,
    String lessonId,
    int schemaVersion,
  ) {
    final id = fields.string('id');
    if (!id.startsWith('$lessonId.')) {
      throw FormatException('Section id must start with "$lessonId."', id);
    }
    final kind = fields.oneOf('kind', SectionKind.values);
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

  final String id;
  final SectionKind kind;
  final String title;
  final String body;
  final List<String>? items;
  final CodeExample? code;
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

  factory CodeExample._fromFields(JsonFields fields, int schemaVersion) =>
      CodeExample(
        language: fields.oneOf('language', CodeLanguage.values),
        variant: fields.oneOf('variant', CodeVariant.values),
        source: fields.string('source'),
        expectedOutput: fields.optionalString('expectedOutput'),
        explanation: fields.string('explanation'),
        realWorld: RealWorldExample.optionalFrom(
          fields,
          schemaVersion: schemaVersion,
        ),
      );

  final CodeLanguage language;
  final CodeVariant variant;
  final String source;

  /// Exact stdout, verified in CI. `null` when the snippet is a fragment.
  final String? expectedOutput;
  final String explanation;

  /// Shown after the reveal, when the lesson has one.
  final RealWorldExample? realWorld;
}
