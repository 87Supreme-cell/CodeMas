import 'package:flutter/foundation.dart';

import 'json_fields.dart';

/// Where the learner last was, so the home page can offer to resume.
/// Stored on the device only.
@immutable
class ResumePoint {
  const ResumePoint({
    required this.lessonId,
    required this.sectionId,
    required this.updatedAt,
  });

  factory ResumePoint.fromJson(Map<String, Object?> json) {
    final fields = JsonFields(json);
    final raw = fields.string('updatedAt');
    final updatedAt = DateTime.tryParse(raw);
    if (updatedAt == null) {
      throw FormatException('"updatedAt" must be an ISO-8601 date', raw);
    }
    return ResumePoint(
      lessonId: fields.string('lessonId'),
      sectionId: fields.string('sectionId'),
      updatedAt: updatedAt.toUtc(),
    );
  }

  final String lessonId;
  final String sectionId;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
        'lessonId': lessonId,
        'sectionId': sectionId,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  @override
  bool operator ==(Object other) =>
      other is ResumePoint &&
      other.lessonId == lessonId &&
      other.sectionId == sectionId &&
      other.updatedAt == updatedAt;

  @override
  int get hashCode => Object.hash(lessonId, sectionId, updatedAt);
}
