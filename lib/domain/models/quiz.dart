import 'json_fields.dart';
import 'real_world_example.dart';
import 'schema_version.dart';

const int _minChoices = 2;
const int _maxChoices = 5;
const double _passFraction = 0.8;

/// Correct answers needed to pass a quiz of [questionCount] questions: 80%,
/// rounded up.
int passMarkFor(int questionCount) => (questionCount * _passFraction).ceil();

/// A quiz for one lesson, as described in `docs/contract.md`.
class Quiz {
  const Quiz({
    required this.id,
    required this.lessonId,
    required this.questions,
  });

  factory Quiz.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    final version = fields.schemaVersion(
      oldest: oldestSchemaVersion,
      newest: newestSchemaVersion,
    );
    return Quiz(
      id: fields.string('id'),
      lessonId: fields.string('lessonId'),
      questions: List.unmodifiable(
        fields
            .objects('questions')
            .map((q) => Question._fromFields(q, version)),
      ),
    );
  }

  final String id;
  final String lessonId;
  final List<Question> questions;

  /// Correct answers needed to pass: 80% of the questions, rounded up.
  int get passMark => passMarkFor(questions.length);
}

class Question {
  const Question({
    required this.id,
    required this.prompt,
    required this.choices,
    required this.correctChoiceId,
    required this.explanation,
    this.realWorld,
  });

  factory Question._fromFields(JsonFields fields, int schemaVersion) {
    final id = fields.string('id');
    final choices = fields
        .objects('choices', minLength: _minChoices)
        .map(Choice._fromFields)
        .toList(growable: false);
    if (choices.length > _maxChoices) {
      throw FormatException('At most $_maxChoices choices allowed', id);
    }
    final choiceIds = choices.map((c) => c.id).toSet();
    if (choiceIds.length != choices.length) {
      throw FormatException('Choice ids must be unique', id);
    }
    final correctChoiceId = fields.string('correctChoiceId');
    if (!choiceIds.contains(correctChoiceId)) {
      throw FormatException('correctChoiceId matches no choice', id);
    }
    return Question(
      id: id,
      prompt: fields.string('prompt'),
      choices: List.unmodifiable(choices),
      correctChoiceId: correctChoiceId,
      explanation: fields.string('explanation'),
      realWorld: RealWorldExample.optionalFrom(
        fields,
        schemaVersion: schemaVersion,
      ),
    );
  }

  final String id;
  final String prompt;
  final List<Choice> choices;
  final String correctChoiceId;
  final String explanation;

  /// Shown with the explanation after answering, when the quiz has one.
  final RealWorldExample? realWorld;

  bool isCorrect(String choiceId) => choiceId == correctChoiceId;
}

class Choice {
  const Choice({required this.id, required this.text});

  factory Choice._fromFields(JsonFields fields) =>
      Choice(id: fields.string('id'), text: fields.string('text'));

  final String id;
  final String text;
}
