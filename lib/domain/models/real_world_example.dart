import 'json_fields.dart';
import 'schema_version.dart';

/// The lesson's idea in use in a real product or process, shown after the
/// learner reveals an output or answers a question. A concrete case makes
/// the abstract rule easier to remember, and gives the AI teacher something
/// specific to cite.
class RealWorldExample {
  const RealWorldExample({
    required this.setting,
    required this.scenario,
    required this.takeaway,
  });

  factory RealWorldExample._fromFields(JsonFields fields) => RealWorldExample(
        setting: fields.string('setting'),
        scenario: fields.string('scenario'),
        takeaway: fields.string('takeaway'),
      );

  /// Reads the optional `realWorld` object from [fields], rejecting it in
  /// files older than [realWorldSinceVersion].
  static RealWorldExample? optionalFrom(
    JsonFields fields, {
    required int schemaVersion,
  }) {
    final json = fields.optionalObject('realWorld');
    if (json == null) return null;
    if (schemaVersion < realWorldSinceVersion) {
      throw FormatException(
        '"realWorld" needs schemaVersion $realWorldSinceVersion or later',
        schemaVersion,
      );
    }
    return RealWorldExample._fromFields(json);
  }

  /// Where this happens, e.g. "Banking app".
  final String setting;

  /// What goes right or wrong there, in a sentence or two.
  final String scenario;

  /// The one thing to remember.
  final String takeaway;
}
