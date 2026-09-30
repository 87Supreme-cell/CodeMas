import 'models/lesson.dart';
import 'models/project.dart';
import 'models/teacher_notes.dart';

const int minStops = 6;
const int maxStops = 10;

/// Under 8 files, counting the driver.
const int maxProjectPaths = 7;

/// "About 400 lines", as a hard limit on every file plus the driver.
const int maxProjectLines = 400;
const int maxDriverLines = 20;
const int _minHints = 2;
const int _maxHints = 3;
const int _maxMistakes = 3;
const int _minQuestions = 2;
const int _maxQuestions = 4;

final RegExp _kebab = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');
final RegExp _commit = RegExp(r'^[0-9a-f]{40}$');
final RegExp _repo = RegExp(r'^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$');
final RegExp _moduleName = RegExp(
  r'''\bfrom\s+['"]([^'"]+)['"]|\bimport\s+['"]([^'"]+)['"]|\brequire\(\s*['"]([^'"]+)['"]''',
);

// Content paths become jsDelivr URL paths (controller ruling): reject
// anything that isn't a plain relative path once it is dropped into
// `https://cdn.jsdelivr.net/gh/<repo>@<commit>/<path>`.
final RegExp _unsafePathChars = RegExp(r'[\\?#%\s]');

const Map<CodeLanguage, String> _extensions = {
  CodeLanguage.python: '.py',
  CodeLanguage.typescript: '.ts',
  CodeLanguage.sql: '.sql',
};

/// Every rule in the "Projects" section of `docs/contract.md` that can be
/// checked without the fetched files, each in words a content author can
/// act on. Empty when the project is good. The contract test runs this;
/// the app does not.
List<String> checkProject(Project project) => List.unmodifiable([
      ..._checkHeader(project),
      ..._checkPaths(project),
      ..._checkTour(project),
    ]);

/// The rules that need the fetched text of every file ([texts] by path,
/// driver included). `tool/verify_projects.dart` runs this.
List<String> checkProjectFiles(Project project, Map<String, String> texts) {
  final lineCounts = {
    for (final entry in texts.entries) entry.key: codeLines(entry.value).length,
  };
  final total = lineCounts.values.fold(0, (sum, count) => sum + count);
  return List.unmodifiable([
    for (final path in project.allPaths)
      if (!texts.containsKey(path)) '$path: no text for this file',
    if (total > maxProjectLines)
      'the project has $total lines; at most $maxProjectLines',
    for (final stop in project.tour)
      if (lineCounts[stop.file] case final count? when stop.lines.end > count)
        '${stop.id}: lines ${stop.lines} go past line $count, the last line '
            'of ${stop.file}',
    if (project.language == CodeLanguage.typescript)
      for (final entry in texts.entries)
        for (final name in importSpecifiers(entry.value))
          if (!name.startsWith('.'))
            '${entry.key}: imports "$name"; only relative imports are allowed',
  ]);
}

/// The module names [source] imports, exports from or requires, in order.
List<String> importSpecifiers(String source) => List.unmodifiable([
      for (final match in _moduleName.allMatches(source))
        match.group(1) ?? match.group(2) ?? match.group(3)!,
    ]);

List<String> _checkHeader(Project project) => [
      if (!_kebab.hasMatch(project.id)) 'id "${project.id}" must be kebab-case',
      if (!_repo.hasMatch(project.repo))
        'repo "${project.repo}" must be <owner>/<repo>',
      if (!_commit.hasMatch(project.commit))
        'commit "${project.commit}" must be a 40-character lowercase SHA',
      if (!allowedLicences.contains(project.licence))
        'licence "${project.licence}" must be one of '
            '${allowedLicences.join(', ')}',
    ];

/// A path is safe once it is dropped into a jsDelivr URL when it has no
/// leading slash, no `.` or `..` segment, no empty segment (so no leading
/// or doubled slash), and none of `\`, `?`, `#`, `%` or whitespace.
bool _isUnsafePath(String path) =>
    path.startsWith('/') ||
    _unsafePathChars.hasMatch(path) ||
    path.split('/').any((s) => s.isEmpty || s == '.' || s == '..');

List<String> _unsafePathProblems(Iterable<String> paths) => [
      for (final path in paths)
        if (_isUnsafePath(path))
          '$path: paths must be plain relative paths (no empty, . or .. '
              'segments, no leading /, and no \\, ?, #, % or spaces)',
    ];

List<String> _checkPaths(Project project) {
  final paths = project.allPaths;
  final extension = _extensions[project.language]!;
  final driver = project.driver;
  final driverLines = driver == null ? 0 : codeLines(driver.source).length;
  // Every path that will become a jsDelivr URL path: the files, the
  // driver (both already in `paths`), and every stop's file and run
  // files, deduplicated so a path checked twice reports once.
  final checkedPaths = <String>{
    ...paths,
    for (final stop in project.tour) stop.file,
    for (final stop in project.tour)
      if (stop.run case final run?) ...run.files,
  };
  return [
    if (paths.toSet().length != paths.length)
      'files: every path must be listed once, and the driver must not be '
          'one of them',
    if (paths.length > maxProjectPaths)
      'the project has ${paths.length} files counting the driver; at most '
          '$maxProjectPaths',
    for (final path in paths)
      if (!path.endsWith(extension))
        '$path: files in a ${project.language.label} project end in '
            '$extension',
    if (driver != null && driverLines > maxDriverLines)
      'driver: ${driver.path} has $driverLines lines; at most '
          '$maxDriverLines',
    ..._unsafePathProblems(checkedPaths),
  ];
}

List<String> _checkTour(Project project) {
  final tour = project.tour;
  final ids = [for (final stop in tour) stop.id];
  return [
    if (tour.length < minStops || tour.length > maxStops)
      'tour: has ${tour.length} stops; it needs $minStops to $maxStops',
    if (ids.toSet().length != ids.length) 'tour: stop ids must be unique',
    if (!tour.any((stop) => stop.kind == StopKind.predict))
      'tour: needs at least one predict stop',
    if (!tour.any((stop) => stop.kind == StopKind.run))
      'tour: needs at least one run stop',
    for (final stop in tour) ..._checkStop(project, stop),
  ];
}

List<String> _checkStop(Project project, TourStop stop) {
  final id = stop.id;
  final slug = id.substring(project.id.length + 1);
  final driver = project.driver;
  final driverLines = driver == null ? 0 : codeLines(driver.source).length;
  return [
    if (!_kebab.hasMatch(slug))
      '$id: the part after "${project.id}." must be kebab-case',
    if (!project.allPaths.contains(stop.file))
      '$id: file "${stop.file}" is not one of the project\'s files',
    if (driver != null &&
        stop.file == driver.path &&
        stop.lines.end > driverLines)
      '$id: lines ${stop.lines} go past line $driverLines, the last line of '
          '${driver.path}',
    ..._checkHelp(stop),
    if (stop.run case final run?) ..._checkRun(project, id, run),
  ];
}

List<String> _checkHelp(TourStop stop) {
  final id = stop.id;
  final help = stop.help;
  final hints = help.hints.length;
  final questions = help.questions.length;
  return [
    if (help.sectionId != id) '$id: help.sectionId must be "$id"',
    if (help.walkthrough.isNotEmpty)
      '$id: help.walkthrough must be empty; the tour is the walkthrough',
    if (stop.isScored && (hints < _minHints || hints > _maxHints))
      '$id: a predict or run stop needs $_minHints to $_maxHints hints',
    if (!stop.isScored && hints > _maxHints) '$id: at most $_maxHints hints',
    if (help.mistakes.length > _maxMistakes)
      '$id: at most $_maxMistakes common mistakes',
    if (questions < _minQuestions || questions > _maxQuestions)
      '$id: needs $_minQuestions to $_maxQuestions learner questions',
  ];
}

List<String> _checkRun(Project project, String id, RecordedRun run) {
  final folder = run.folder;
  final where = folder.isEmpty ? '(the top level)' : folder;
  return [
    if (run.files.toSet().length != run.files.length)
      '$id: run.files must list each file once',
    for (final path in run.files) ...[
      if (!project.allPaths.contains(path))
        '$id: run file "$path" is not one of the project\'s files',
      if (project.language != CodeLanguage.sql && !path.startsWith(folder))
        '$id: run file "$path" must be in "$where", the entry\'s folder, or '
            'below it',
    ],
  ];
}
