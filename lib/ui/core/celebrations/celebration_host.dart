import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../view_models/celebrations_viewmodel.dart';
import 'celebration_overlay.dart';

/// Shows each celebration [CelebrationsViewModel] hands over. It wraps the
/// tab shell, so the quiz, the tutor session and the tour celebrate without
/// knowing about overlays. A new celebration replaces one still showing.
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
    _showing?.dismiss();
    _showing = CelebrationOverlay.show(
      context,
      celebration,
      onAction: () => GoRouter.of(context).push(Routes.finished),
    );
  }

  @override
  void dispose() {
    _celebrations.removeListener(_showPending);
    _showing?.dismiss();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
