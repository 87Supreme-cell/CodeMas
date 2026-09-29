import 'code_lines.dart';
import 'json_fields.dart';

/// Who proves a round's mistake is a mistake: CI's validator or parser, or
/// the reviewer (for readability mistakes that are still valid code).
enum MistakeCheck { validator, review }

// The keys a round's `mistake` object may have; any other key is rejected.
const Set<String> _mistakeKeys = {
  'line',
  'explanation',
  'checkedBy',
  'fixed',
  'changedLines',
  'validatorMessage',
};

/// The one mistake planted in a find-the-mistake round's snippet, and the
/// corrected snippet, as described in `docs/contract.md`.
class PlantedMistake {
  const PlantedMistake({
    required this.line,
    required this.explanation,
    required this.checkedBy,
    required this.fixed,
    required this.changedLines,
    this.validatorMessage,
  });

  /// Reads a round's `mistake` object. [snippet] is the round's code: the
  /// mistake's line must be one of its lines and one of `changedLines`, and
  /// every changed line of `fixed` must differ from the snippet's line with
  /// the same number.
  factory PlantedMistake.fromFields(
    JsonFields fields, {
    required String snippet,
  }) {
    fields.onlyKeys(_mistakeKeys);
    final snippetLines = codeLines(snippet);
    final line = fields.integer('line', min: 1);
    if (line > snippetLines.length) {
      throw FormatException(
        '"line" must be within the snippet\'s ${snippetLines.length} lines',
        line,
      );
    }
    final checkedBy = fields.oneOf('checkedBy', MistakeCheck.values);
    final fixed = fields.string('fixed');
    final changedLines = fields.integerList('changedLines', min: 1);
    _checkChangedLines(changedLines, snippetLines, codeLines(fixed));
    if (!changedLines.contains(line)) {
      throw FormatException(
        '"line" must be one of "changedLines": the line to tap is a line '
        'the fix changes',
        line,
      );
    }
    return PlantedMistake(
      line: line,
      explanation: fields.string('explanation'),
      checkedBy: checkedBy,
      fixed: fixed,
      changedLines: changedLines,
      validatorMessage: _validatorMessage(fields, checkedBy),
    );
  }

  /// The 1-based line with the mistake, counted as the code card shows it.
  final int line;

  /// Why that line is wrong, shown after the learner taps a line.
  final String explanation;

  final MistakeCheck checkedBy;

  /// The whole snippet with the mistake corrected.
  final String fixed;

  /// Lines of [fixed] that differ from the snippet, ascending; marked when
  /// the fixed snippet is shown.
  final List<int> changedLines;

  /// A fragment of the validator's own error text. Present exactly when
  /// [checkedBy] is [MistakeCheck.validator]; CI checks the error is real.
  final String? validatorMessage;
}

String? _validatorMessage(JsonFields fields, MistakeCheck checkedBy) {
  if (checkedBy == MistakeCheck.validator) {
    return fields.string('validatorMessage');
  }
  if (fields.has('validatorMessage')) {
    throw const FormatException(
      '"validatorMessage" is only for rounds checked by the validator',
    );
  }
  return null;
}

void _checkChangedLines(
  List<int> changed,
  List<String> snippet,
  List<String> fixed,
) {
  for (final (index, line) in changed.indexed) {
    if (index > 0 && line <= changed[index - 1]) {
      throw FormatException(
        '"changedLines" must be ascending, with no repeats',
        changed,
      );
    }
    if (line > fixed.length) {
      throw FormatException(
        'changedLines: line $line is past the last line of "fixed" '
        '(${fixed.length})',
        line,
      );
    }
    final isAdded = line > snippet.length;
    if (!isAdded && fixed[line - 1] == snippet[line - 1]) {
      throw FormatException(
        'changedLines: line $line of "fixed" is the same as in the snippet',
        line,
      );
    }
  }
}
