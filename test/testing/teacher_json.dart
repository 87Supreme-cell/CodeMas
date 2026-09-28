/// A teacher-notes file for `sampleLesson` in `fakes.dart`, as decoded JSON.
/// It parses, but it is not a complete set of notes (see
/// `sampleTeacherNotes` for one that passes `checkTeacherNotes`). Every call
/// returns a fresh copy, so a test can break one field.
Map<String, Object?> validTeacherNotesJson() => {
      'schemaVersion': 4,
      'lessonId': 'sample',
      'sections': [
        {
          'sectionId': 'sample.intro',
          'hints': <Object?>[],
          'walkthrough': <Object?>[],
          'mistakes': <Object?>[],
          'questions': [
            {
              'question': 'Why read before running?',
              'answer': 'Reading first tells you what to look for.',
            },
            {
              'question': 'How long does this take?',
              'answer': 'A few minutes.'
            },
          ],
        },
        {
          'sectionId': 'sample.code',
          'hints': [
            'Look at what print is given.',
            'print is given the text hi.',
          ],
          'walkthrough': [
            {
              'lines': [1, 1],
              'text': 'main calls print with the text hi.',
            },
          ],
          'mistakes': [
            {
              'mistake': 'Expecting the quotes to print.',
              'why': 'Quotes only mark where the text starts and ends.',
            },
          ],
          'questions': [
            {
              'question': 'What is main?',
              'answer': 'Where the program starts.'
            },
            {
              'question': 'What does => mean?',
              'answer': 'The function returns this one expression.',
            },
          ],
        },
      ],
      'quiz': [
        {
          'questionId': 'q1',
          'choices': [
            {
              'choiceId': 'b',
              'tempting': 'It sounds sure of itself.',
              'reread': 'sample.code',
            },
          ],
        },
      ],
      'session': {
        'start': 'hello',
        'steps': [
          {
            'id': 'hello',
            'kind': 'say',
            'text': 'Hi! Read this line.',
            'next': 'ask',
            'sectionId': 'sample.code',
            'lines': [1, 1],
            'showOutput': 'sample.code',
          },
          {
            'id': 'ask',
            'kind': 'ask',
            'text': 'What does it print?',
            'choices': [
              {
                'text': 'hi',
                'correct': true,
                'reaction': 'Yes.',
                'next': 'bye'
              },
              {
                'text': 'main',
                'correct': false,
                'reaction': 'Not quite.',
                'next': 'bye',
              },
            ],
          },
          {
            'id': 'bye',
            'kind': 'end',
            'text': 'Done.',
            'openFocusedGood': true,
          },
        ],
      },
    };
