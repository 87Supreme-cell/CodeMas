import 'package:flutter/foundation.dart';

import 'json_fields.dart';

/// A learner's progress through one lesson. Stored on the device only.
///
/// Immutable: every change returns a new [Progress].
@immutable
class Progress {
  const Progress({
    required this.lessonId,
    required this.sectionsViewed,
    required this.quizBestScore,
    required this.quizAttempts,
    required this.completedAt,
  });

  const Progress.empty(this.lessonId)
      : sectionsViewed = const {},
        quizBestScore = null,
        quizAttempts = 0,
        completedAt = null;

  factory Progress.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    return Progress(
      lessonId: fields.string('lessonId'),
      sectionsViewed: Set.unmodifiable(
        fields.optionalStrings('sectionsViewed') ?? const <String>[],
      ),
      quizBestScore: fields.optionalInteger('quizBestScore'),
      quizAttempts: fields.integer('quizAttempts'),
      completedAt: _parseUtc(fields.optionalString('completedAt')),
    );
  }

  final String lessonId;
  final Set<String> sectionsViewed;
  final int? quizBestScore;
  final int quizAttempts;
  final DateTime? completedAt;

  bool get isCompleted => completedAt != null;

  Progress withSectionViewed(String sectionId) => _copy(
        sectionsViewed: Set.unmodifiable({...sectionsViewed, sectionId}),
      );

  Progress withQuizAttempt(int score) {
    final best = quizBestScore;
    return _copy(
      quizBestScore: best == null || score > best ? score : best,
      quizAttempts: quizAttempts + 1,
    );
  }

  /// Sets [completedAt] the first time only; later calls keep the original.
  Progress markCompleted(DateTime when) =>
      isCompleted ? this : _copy(completedAt: when.toUtc());

  Map<String, Object?> toJson() => {
        'lessonId': lessonId,
        'sectionsViewed': sectionsViewed.toList()..sort(),
        'quizBestScore': quizBestScore,
        'quizAttempts': quizAttempts,
        'completedAt': completedAt?.toIso8601String(),
      };

  Progress _copy({
    Set<String>? sectionsViewed,
    int? quizBestScore,
    int? quizAttempts,
    DateTime? completedAt,
  }) =>
      Progress(
        lessonId: lessonId,
        sectionsViewed: sectionsViewed ?? this.sectionsViewed,
        quizBestScore: quizBestScore ?? this.quizBestScore,
        quizAttempts: quizAttempts ?? this.quizAttempts,
        completedAt: completedAt ?? this.completedAt,
      );

  @override
  bool operator ==(Object other) =>
      other is Progress &&
      other.lessonId == lessonId &&
      setEquals(other.sectionsViewed, sectionsViewed) &&
      other.quizBestScore == quizBestScore &&
      other.quizAttempts == quizAttempts &&
      other.completedAt == completedAt;

  @override
  int get hashCode => Object.hash(
        lessonId,
        Object.hashAllUnordered(sectionsViewed),
        quizBestScore,
        quizAttempts,
        completedAt,
      );
}

DateTime? _parseUtc(String? value) {
  if (value == null) return null;
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException('"completedAt" must be an ISO-8601 date', value);
  }
  return parsed.toUtc();
}
