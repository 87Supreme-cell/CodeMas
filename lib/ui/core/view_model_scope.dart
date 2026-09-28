import 'package:flutter/widgets.dart';

/// Creates a screen's view model once and keeps it while the screen is on
/// the navigation stack.
///
/// go_router calls a route's builder again whenever the stack changes, for
/// example when a page is pushed on top and popped again. Creating the view
/// model inside the builder made a new one each time: the screen reloaded
/// from scratch and lost its scroll position. This widget's state outlives
/// those rebuilds, so [create] runs once per visit.
class ViewModelScope<T extends Object> extends StatefulWidget {
  const ViewModelScope({
    required this.create,
    required this.builder,
    super.key,
  });

  final T Function(BuildContext context) create;
  final Widget Function(BuildContext context, T viewModel) builder;

  @override
  State<ViewModelScope<T>> createState() => _ViewModelScopeState<T>();
}

class _ViewModelScopeState<T extends Object> extends State<ViewModelScope<T>> {
  late final T _viewModel = widget.create(context);

  @override
  Widget build(BuildContext context) => widget.builder(context, _viewModel);
}
