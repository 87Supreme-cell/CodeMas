import 'package:flutter/foundation.dart';

import '../../../domain/models/help_budget.dart';
import '../../teacher/view_models/help_gate.dart';
import 'tour_viewmodel.dart';

/// The help gate for one tour stop: the tour's shared budget, limiting
/// help only while that stop is unanswered.
class TourHelpGate implements HelpGate {
  TourHelpGate({required TourViewModel viewModel, required this.stopId})
      : _viewModel = viewModel;

  final TourViewModel _viewModel;
  final String stopId;

  @override
  bool get isLimited => _viewModel.isHelpLimited(stopId);

  @override
  int get usesLeft => _viewModel.usesLeft;

  @override
  int get maxUses => HelpBudget.maxUses;

  @override
  Duration? get refillIn => _viewModel.refillIn;

  @override
  bool get isLocked => isLimited && usesLeft == 0;

  @override
  bool trySpend() => _viewModel.spendHelp(stopId);

  @override
  void refresh() => _viewModel.refreshBudget();

  @override
  void addListener(VoidCallback listener) => _viewModel.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _viewModel.removeListener(listener);
}
