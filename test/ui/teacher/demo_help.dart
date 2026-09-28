import 'package:reading_good_code/domain/models/lesson.dart';
import 'package:reading_good_code/domain/models/teacher_notes.dart';

/// A three-line code section, so the walkthrough has ranges to step through.
const demoSection = Section(
  id: 'demo.code',
  kind: SectionKind.code,
  title: 'Demo code',
  body: 'Read it.',
  code: CodeExample(
    language: CodeLanguage.dart,
    variant: CodeVariant.good,
    source: "void main() {\n  print('hi');\n}\n",
    expectedOutput: 'hi\n',
    explanation: 'Prints hi.',
  ),
);

const demoHelp = SectionHelp(
  sectionId: 'demo.code',
  hints: ['Nudge.', 'Closer.', 'Nearly the answer.'],
  walkthrough: [
    Walkthrough(lines: LineRange(1, 1), text: 'main starts here.'),
    Walkthrough(lines: LineRange(2, 3), text: 'print writes hi.'),
  ],
  mistakes: [
    Mistake(
      mistake: 'Forgetting the braces.',
      why: 'Without them the body is one expression.',
    ),
  ],
  questions: [
    LearnerQuestion(
      question: 'Why main?',
      answer: 'Dart starts every program at main.',
    ),
    LearnerQuestion(
      question: 'What is print?',
      answer: 'A function that writes a line of text.',
    ),
  ],
);
