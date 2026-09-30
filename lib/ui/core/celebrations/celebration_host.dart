import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../view_models/celebrations_viewmodel.dart';
import 'celebration_overlay.dart';

/// Shows each celebration [CelebrationsViewModel] hands over. It wraps the
/// tab shell, so the quiz, the tutor session and the tour celebrate without
/// knowing about overlays. A new celebration replaces a timed one still
/// showing; while the waiting Finished dialog is open, later ones are dropped,
/// so dialogs never stack and the certificate offer is never lost.
class CelebrationHost extends StatefulWidget {
  const CelebrationHost({required this.child, super.key});

  final Widget child;

  @override
  State<CelebrationHost> createState() => _CelebrationHostState();
}

class _CelebrationHostState extends State<CelebrationHost> {
  late final CelebrationsViewModel _celebrations =
      context.read<CelebrationsViewModel>();
  CelebrationHandle? _showing;

  @override
  void initState() {
    super.initState();
    _celebrations.addListener(_showPending);
    // One set while no host was mounted is shown now, not at a later moment.
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPending());
  }

  void _showPending() {
    if (!mounted) return;
    final celebration = _celebrations.takePending();
    if (celebration == null) return;
    if (_showing case final showing?
        when showing.isModal && showing.isShowing) {
      return;
    }
    _showing?.dismiss();
    // Looked up now: the action runs after the dialog has closed, when this
    // host may no longer be mounted.
    final router = GoRouter.maybeOf(context);
    _showing = CelebrationOverlay.show(
      context,
      celebration,
      onAction: () => router?.push(Routes.finished),
    );
  }

  @override
  void dispose() {
    _celebrations.removeListener(_showPending);
    // The waiting dialog belongs to the root navigator, which closes it
    // itself; removing a route while the tree is torn down is not allowed.
    if (_showing case final showing? when !showing.isModal) showing.dismiss();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
