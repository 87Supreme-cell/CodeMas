import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/view_models/session_viewmodel.dart';
import '../view_models/home_viewmodel.dart';
import 'home_screen.dart';

/// Gates [HomeScreen] behind the saved language loading (see R1 in
/// `routing/router.dart`), and builds its [HomeViewModel] exactly once.
///
/// [session] is listened to directly (not through go_router) because
/// GoRouter only re-invokes a route's `builder` when the matched route list
/// changes, not on every `refreshListenable` notification at the same
/// location. Listening here also means later session changes — e.g.
/// choosing a language on the profile page while this route is still
/// mounted underneath it — only toggle the spinner/[HomeScreen], never
/// recreate the view model or restart its load.
class HomeRoute extends StatefulWidget {
  const HomeRoute({required this.session, super.key});

  final SessionViewModel session;

  @override
  State<HomeRoute> createState() => _HomeRouteState();
}

class _HomeRouteState extends State<HomeRoute> {
  HomeViewModel? _viewModel;

  @override
  void initState() {
    super.initState();
    widget.session.addListener(_onSessionChanged);
  }

  @override
  void dispose() {
    widget.session.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _onSessionChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.session.isLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    // Built once, the first time the saved language has loaded; `??=` skips
    // this entirely on every later rebuild, so the focus below is only ever
    // read at that moment.
    final viewModel = _viewModel ??= HomeViewModel(
      languageRepository: context.read(),
      lessonRepository: context.read(),
      sessionRepository: context.read(),
      focus: widget.session.language,
    );
    return HomeScreen(viewModel: viewModel);
  }
}
