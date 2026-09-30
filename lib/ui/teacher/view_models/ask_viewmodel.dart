import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/repositories/ai_teacher/ai_teacher_repository.dart';
import '../../../domain/ai_teacher/answer_parser.dart';
import '../../../domain/ai_teacher/grounding.dart';
import '../../../domain/ai_teacher/tour_grounding.dart';
import '../../../domain/models/ai_provider.dart';
import '../../../domain/models/chat.dart';
import 'help_gate.dart';

/// One question and the answer so far.
class ChatExchange {
  const ChatExchange({
    required this.question,
    this.answer = '',
    this.error,
    this.finished = false,
    this.stopped = false,
  });

  final String question;

  /// The raw reply text so far, citation markers included.
  final String answer;
  final AiError? error;
  final bool finished;

  /// The learner pressed Stop.
  final bool stopped;

  ChatExchange copyWith({
    String? answer,
    AiError? error,
    bool? finished,
    bool? stopped,
  }) =>
      ChatExchange(
        question: question,
        answer: answer ?? this.answer,
        error: error ?? this.error,
        finished: finished ?? this.finished,
        stopped: stopped ?? this.stopped,
      );
}

/// The learner's own questions about one section, for as long as the
/// Ask the teacher sheet is open.
class AskViewModel extends ChangeNotifier {
  /// Questions about a lesson section.
  AskViewModel({
    required AiTeacherRepository repository,
    required AskContext context,
    HelpGate? gate,
  }) : this._(repository, () => repository.ground(context), gate);

  /// Questions about a tour stop.
  AskViewModel.forTour({
    required AiTeacherRepository repository,
    required TourAskContext context,
    HelpGate? gate,
  }) : this._(repository, () => repository.groundTour(context), gate);

  AskViewModel._(this._repository, this._ground, this._gate);

  static const int maxQuestions = 10;

  final AiTeacherRepository _repository;
  final Future<Grounding> Function() _ground;
  final HelpGate? _gate;

  Grounding? _grounding;
  List<ChatExchange> _exchanges = const [];
  StreamSubscription<ReplyEvent>? _reply;
  bool _answering = false;
  bool _disposed = false;

  /// Goes up with every ask and every Stop, so an ask still waiting for its
  /// grounding can tell it has been overtaken.
  int _generation = 0;

  AiProvider? get provider => _repository.activeProvider;

  bool get isSetUp => provider != null;

  List<ChatExchange> get exchanges => _exchanges;

  bool get isAnswering => _answering;

  bool get isFull => _exchanges.length >= maxQuestions;

  /// The tour's help budget is spent for this stop.
  bool get isLocked => _gate?.isLocked ?? false;

  bool get canAsk => isSetUp && !isAnswering && !isFull && !isLocked;

  ParsedAnswer parsed(ChatExchange exchange) =>
      parseAnswer(exchange.answer, _grounding?.citable ?? const {});

  Future<void> ask(String question) async {
    final text = question.trim();
    if (text.isEmpty || !canAsk) return;
    if (_gate case final gate? when !gate.trySpend()) return;
    final turns = [..._history(), ChatTurn(ChatRole.user, text)];
    _exchanges =
        List.unmodifiable([..._exchanges, ChatExchange(question: text)]);
    _answering = true;
    final generation = ++_generation;
    notifyListeners();
    final Grounding grounding;
    try {
      grounding = _grounding ??= await _ground();
    } on Object catch (error) {
      if (_isCurrent(generation)) {
        _fail(BadResponse('could not prepare the lesson: $error'));
      }
      return;
    }
    if (!_isCurrent(generation)) return;
    _reply = _repository.ask(grounding: grounding, turns: turns).listen(
          _onEvent,
          onDone: _finish,
          onError: (Object error) =>
              _fail(BadResponse('an unexpected error: $error')),
        );
  }

  bool _isCurrent(int generation) =>
      !_disposed && _answering && generation == _generation;

  /// Earlier questions with complete answers, oldest first.
  List<ChatTurn> _history() => [
        for (final exchange in _exchanges)
          if (exchange.error == null &&
              !exchange.stopped &&
              exchange.answer.isNotEmpty) ...[
            ChatTurn(ChatRole.user, exchange.question),
            ChatTurn(ChatRole.assistant, exchange.answer),
          ],
      ];

  void _onEvent(ReplyEvent event) {
    switch (event) {
      case ReplyText(:final text):
        _updateLast((e) => e.copyWith(answer: e.answer + text));
      case ReplyFailed(:final error):
        _fail(error);
    }
  }

  void _fail(AiError error) {
    _updateLast((e) => e.copyWith(error: error));
    _finish();
  }

  void _finish() {
    if (!_answering) return;
    _reply?.cancel();
    _reply = null;
    _answering = false;
    _updateLast((e) => e.copyWith(finished: true));
  }

  void stop() {
    if (!_answering) return;
    _generation++;
    _reply?.cancel();
    _reply = null;
    _answering = false;
    _updateLast((e) => e.copyWith(finished: true, stopped: true));
  }

  void startOver() {
    stop();
    _exchanges = const [];
    notifyListeners();
  }

  void _updateLast(ChatExchange Function(ChatExchange last) change) {
    if (_exchanges.isEmpty || _disposed) return;
    _exchanges = List.unmodifiable([
      ..._exchanges.take(_exchanges.length - 1),
      change(_exchanges.last),
    ]);
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _reply?.cancel();
    super.dispose();
  }
}
