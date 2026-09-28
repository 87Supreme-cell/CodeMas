import 'package:flutter/widgets.dart';

/// Runs [onRevisit] when the page around [child] becomes the top page of
/// its navigator again, for example when a lesson opened from the Learn
/// list is closed.
///
/// Screens keep their view model while other pages open above them (see
/// `ViewModelScope`), so anything those pages change has to be reloaded
/// here rather than by building a new view model.
class ReloadWhenRevisited extends StatefulWidget {
  const ReloadWhenRevisited({
    required this.onRevisit,
    required this.child,
    super.key,
  });

  final VoidCallback onRevisit;
  final Widget child;

  @override
  State<ReloadWhenRevisited> createState() => _ReloadWhenRevisitedState();
}

class _ReloadWhenRevisitedState extends State<ReloadWhenRevisited> {
  bool? _wasCurrent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Registers a dependency, so this runs again whenever it changes.
    final isCurrent = ModalRoute.isCurrentOf(context) ?? true;
    if (isCurrent && _wasCurrent == false) {
      // After this frame: reloading notifies listeners, which must not
      // happen while the tree is building.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onRevisit();
      });
    }
    _wasCurrent = isCurrent;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
