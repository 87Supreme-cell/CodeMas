import 'json_fields.dart';
import 'lesson.dart';
import 'schema_version.dart';

/// An in-app reference guide for one language, shown in the Library tab.
/// It uses the lesson [Section] shape so the teacher can cite it the same way.
class LibraryGuide {
  const LibraryGuide({
    required this.id,
    required this.language,
    required this.title,
    required this.summary,
    required this.sections,
  });

  factory LibraryGuide.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    final version = fields.schemaVersion(
      oldest: languageFilesSinceVersion,
      newest: newestSchemaVersion,
    );
    final id = fields.string('id');
    return LibraryGuide(
      id: id,
      language: fields.oneOf('languageId', CodeLanguage.values),
      title: fields.string('title'),
      summary: fields.string('summary'),
      sections: List.unmodifiable(
        fields.objects('sections').map(
              (s) => Section.fromFields(s, ownerId: id, schemaVersion: version),
            ),
      ),
    );
  }

  final String id;
  final CodeLanguage language;
  final String title;
  final String summary;
  final List<Section> sections;
}
