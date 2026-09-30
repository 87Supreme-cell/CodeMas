import 'json_fields.dart';
import 'lesson.dart';
import 'schema_version.dart';
import 'teacher_notes.dart';

/// The only licences a project may carry, as SPDX identifiers.
const Set<String> allowedLicences = {
  'MIT',
  'ISC',
  'BSD-2-Clause',
  'BSD-3-Clause',
};

/// The languages a project may be written in.
const Set<CodeLanguage> projectLanguages = {
  CodeLanguage.python,
  CodeLanguage.typescript,
  CodeLanguage.sql,
};

const int _lineRangeLength = 2;
const int _minChoices = 2;
const int _maxChoices = 4;

// The keys each object in a project file may have; any other key is
// rejected, so a typo fails instead of being ignored.
const Set<String> _projectKeys = {
  'schemaVersion',
  'id',
  'title',
  'summary',
  'language',
  'repo',
  'commit',
  'licence',
  'licenceFile',
  'copyright',
  'excerpt',
  'files',
  'driver',
  'tour',
};
const Set<String> _driverKeys = {'path', 'source'};
const Set<String> _stopKeys = {
  'id',
  'kind',
  'title',
  'file',
  'lines',
  'explanation',
  'question',
  'run',
  'help',
};
const Set<String> _questionKeys = {'prompt', 'choices', 'correctChoiceId'};
const Set<String> _choiceKeys = {'id', 'text', 'why'};
const Set<String> _runKeys = {'prompt', 'files', 'expectedOutput'};

enum StopKind { read, predict, run }

/// A small open-source project and its guided tour, as described in the
/// "Projects" section of `docs/contract.md`. Its files are fetched from
/// jsDelivr at [commit]; only the [driver] ships inside the app.
class Project {
  const Project({
    required this.id,
    required this.title,
    required this.summary,
    required this.language,
    required this.repo,
    required this.commit,
    required this.licence,
    required this.licenceFile,
    required this.copyright,
    required this.files,
    required this.tour,
    this.excerpt,
    this.driver,
  });

  factory Project.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json)..onlyKeys(_projectKeys);
    fields.schemaVersion(
      oldest: projectsSinceVersion,
      newest: newestSchemaVersion,
    );
    final id = fields.string('id');
    final language = fields.oneOf('language', CodeLanguage.values);
    if (!projectLanguages.contains(language)) {
      throw FormatException(
        '"language" must be one of '
        '${projectLanguages.map((l) => l.name).join(', ')}',
        language.name,
      );
    }
    final driver = fields.optionalObject('driver');
    return Project(
      id: id,
      title: fields.string('title'),
      summary: fields.string('summary'),
      language: language,
      repo: fields.string('repo'),
      commit: fields.string('commit'),
      licence: fields.string('licence'),
      licenceFile: fields.string('licenceFile'),
      copyright: fields.string('copyright'),
      excerpt: fields.optionalString('excerpt'),
      files: fields.strings('files'),
      driver: driver == null ? null : ProjectDriver._fromFields(driver),
      tour: List.unmodifiable(
        fields.objects('tour').map((s) => TourStop._fromFields(s, id)),
      ),
    );
  }

  final String id;
  final String title;
  final String summary;
  final CodeLanguage language;

  /// `<owner>/<repo>` on GitHub.
  final String repo;

  /// The pinned 40-character commit SHA every file is fetched at.
  final String commit;

  /// An SPDX identifier from [allowedLicences].
  final String licence;

  /// The licence file's path in the repo, checked in CI.
  final String licenceFile;

  /// The copyright line, exactly as the licence file has it.
  final String copyright;

  /// Set when the files are an excerpt of a larger project: says so.
  final String? excerpt;

  /// Paths in the repo, fetched when the project opens.
  final List<String> files;

  /// A small file written for this tour, bundled rather than fetched.
  final ProjectDriver? driver;
  final List<TourStop> tour;

  /// Every path a stop or run may name: the fetched files, then the driver.
  List<String> get allPaths => List.unmodifiable([
        ...files,
        if (driver case final driver?) driver.path,
      ]);

  bool isDriver(String path) => driver?.path == path;

  Uri fileUrl(String path) =>
      Uri.parse('https://cdn.jsdelivr.net/gh/$repo@$commit/$path');

  String get originalUrl => 'https://github.com/$repo/tree/$commit';

  TourStop? stopById(String id) {
    for (final stop in tour) {
      if (stop.id == id) return stop;
    }
    return null;
  }

  /// The stop's index in [tour], or -1.
  int indexOfStop(String id) => tour.indexWhere((stop) => stop.id == id);
}

/// A file written for the tour, covered by this repo's licence.
class ProjectDriver {
  const ProjectDriver({required this.path, required this.source});

  factory ProjectDriver._fromFields(JsonFields fields) {
    fields.onlyKeys(_driverKeys);
    return ProjectDriver(
      path: fields.string('path'),
      source: fields.string('source'),
    );
  }

  final String path;
  final String source;
}

/// One stop of a tour: some lines of one file and what they do.
class TourStop {
  const TourStop({
    required this.id,
    required this.kind,
    required this.title,
    required this.file,
    required this.lines,
    required this.explanation,
    required this.help,
    this.question,
    this.run,
  });

  factory TourStop._fromFields(JsonFields fields, String projectId) {
    fields.onlyKeys(_stopKeys);
    final id = fields.string('id');
    if (!id.startsWith('$projectId.')) {
      throw FormatException('Stop id must start with "$projectId."', id);
    }
    final kind = fields.oneOf('kind', StopKind.values);
    final question = fields.optionalObject('question');
    final run = fields.optionalObject('run');
    if ((kind == StopKind.predict) != (question != null)) {
      throw FormatException(
        '"question" must be present for predict stops and absent otherwise',
        id,
      );
    }
    if ((kind == StopKind.run) != (run != null)) {
      throw FormatException(
        '"run" must be present for run stops and absent otherwise',
        id,
      );
    }
    return TourStop(
      id: id,
      kind: kind,
      title: fields.string('title'),
      file: fields.string('file'),
      lines: _lineRange(fields, 'lines'),
      explanation: fields.string('explanation'),
      help: SectionHelp.fromFields(fields.object('help')),
      question: question == null ? null : TourQuestion._fromFields(question),
      run: run == null ? null : RecordedRun._fromFields(run),
    );
  }

  final String id;
  final StopKind kind;
  final String title;

  /// A path from the project's files or its driver.
  final String file;
  final LineRange lines;
  final String explanation;

  /// Offline notes: hints, learner questions, common mistakes.
  final SectionHelp help;

  /// Present exactly on predict stops.
  final TourQuestion? question;

  /// Present exactly on run stops.
  final RecordedRun? run;

  /// Predict and run stops score; read stops don't.
  bool get isScored => kind != StopKind.read;
}

LineRange _lineRange(JsonFields fields, String key) {
  final [start, end] = fields.integers(key, length: _lineRangeLength, min: 1);
  if (end < start) {
    throw FormatException('"$key" must not end before it starts', [start, end]);
  }
  return LineRange(start, end);
}

/// A predict stop's multiple-choice question, with a "why" for every choice.
class TourQuestion {
  const TourQuestion({
    required this.prompt,
    required this.choices,
    required this.correctChoiceId,
  });

  factory TourQuestion._fromFields(JsonFields fields) {
    fields.onlyKeys(_questionKeys);
    final choices = fields
        .objects('choices', minLength: _minChoices)
        .map(TourChoice._fromFields)
        .toList(growable: false);
    if (choices.length > _maxChoices) {
      throw const FormatException('At most $_maxChoices choices allowed');
    }
    final ids = {for (final choice in choices) choice.id};
    if (ids.length != choices.length) {
      throw const FormatException('Choice ids must be unique');
    }
    final correctChoiceId = fields.string('correctChoiceId');
    if (!ids.contains(correctChoiceId)) {
      throw FormatException(
          'correctChoiceId matches no choice', correctChoiceId);
    }
    return TourQuestion(
      prompt: fields.string('prompt'),
      choices: List.unmodifiable(choices),
      correctChoiceId: correctChoiceId,
    );
  }

  final String prompt;
  final List<TourChoice> choices;
  final String correctChoiceId;

  bool isCorrect(String choiceId) => choiceId == correctChoiceId;

  TourChoice get correctChoice =>
      choices.firstWhere((choice) => choice.id == correctChoiceId);

  TourChoice? choice(String id) {
    for (final choice in choices) {
      if (choice.id == id) return choice;
    }
    return null;
  }
}

class TourChoice {
  const TourChoice({required this.id, required this.text, required this.why});

  factory TourChoice._fromFields(JsonFields fields) {
    fields.onlyKeys(_choiceKeys);
    return TourChoice(
      id: fields.string('id'),
      text: fields.string('text'),
      why: fields.string('why'),
    );
  }

  final String id;
  final String text;

  /// Why this choice is right, or why it is tempting but wrong.
  final String why;
}

/// A run stop's program and its recorded output, verified in CI. [files]
/// are in run order and the last one is the entry point; D2's live Run
/// button needs exactly this.
class RecordedRun {
  const RecordedRun({
    required this.prompt,
    required this.files,
    required this.expectedOutput,
  });

  factory RecordedRun._fromFields(JsonFields fields) {
    fields.onlyKeys(_runKeys);
    return RecordedRun(
      prompt: fields.string('prompt'),
      files: fields.strings('files'),
      expectedOutput: fields.string('expectedOutput'),
    );
  }

  /// What the learner is asked to predict.
  final String prompt;
  final List<String> files;

  /// Exact stdout of the entry point.
  final String expectedOutput;

  String get entry => files.last;

  /// The entry's folder with a trailing `/`, or '' at the top level.
  String get folder {
    final slash = entry.lastIndexOf('/');
    return slash == -1 ? '' : entry.substring(0, slash + 1);
  }

  /// [path] relative to [folder]; [path] must be inside it.
  String relativePath(String path) => path.substring(folder.length);
}
