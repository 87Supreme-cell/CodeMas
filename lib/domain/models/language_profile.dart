import 'json_fields.dart';
import 'lesson.dart';
import 'schema_version.dart';

/// What a link on the Resources page points at.
enum LinkKind {
  officialSite('official-site'),
  organization('organization'),
  docs('docs');

  const LinkKind(this.wireName);

  /// How the kind is spelled in content files.
  final String wireName;
}

/// One official web page for a language.
class LanguageLink {
  const LanguageLink({
    required this.label,
    required this.url,
    required this.kind,
  });

  factory LanguageLink._fromFields(JsonFields fields) {
    final url = fields.string('url');
    if (!url.startsWith('https://')) {
      throw FormatException('"url" must start with https://', url);
    }
    final kindName = fields.string('kind');
    final kind =
        LinkKind.values.where((k) => k.wireName == kindName).firstOrNull;
    if (kind == null) {
      throw FormatException(
        '"kind" must be one of '
        '${LinkKind.values.map((k) => k.wireName).join(', ')}',
        kindName,
      );
    }
    return LanguageLink(label: fields.string('label'), url: url, kind: kind);
  }

  final String label;
  final String url;
  final LinkKind kind;
}

/// What a language is for, its pros and cons, and where it lives officially.
/// One file per language in `content/languages/`.
class LanguageProfile {
  const LanguageProfile({
    required this.language,
    required this.name,
    required this.tagline,
    required this.usedFor,
    required this.pros,
    required this.cons,
    required this.links,
  });

  factory LanguageProfile.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    fields.schemaVersion(
      oldest: languageFilesSinceVersion,
      newest: newestSchemaVersion,
    );
    final links = List<LanguageLink>.unmodifiable(
      fields.objects('links').map(LanguageLink._fromFields),
    );
    if (!links.any((link) => link.kind == LinkKind.officialSite)) {
      throw FormatException(
        '"links" must include an official-site link',
        json['id'],
      );
    }
    return LanguageProfile(
      language: fields.oneOf('id', CodeLanguage.values),
      name: fields.string('name'),
      tagline: fields.string('tagline'),
      usedFor: fields.strings('usedFor', minLength: 3, maxLength: 5),
      pros: fields.strings('pros', minLength: 3, maxLength: 4),
      cons: fields.strings('cons', minLength: 3, maxLength: 4),
      links: links,
    );
  }

  final CodeLanguage language;
  final String name;
  final String tagline;
  final List<String> usedFor;
  final List<String> pros;
  final List<String> cons;
  final List<LanguageLink> links;

  /// The language's main official site; every profile has one.
  LanguageLink get officialSite =>
      links.firstWhere((link) => link.kind == LinkKind.officialSite);
}
