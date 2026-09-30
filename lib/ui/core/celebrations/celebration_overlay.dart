import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../themes/app_palette.dart';
import '../ui/codey.dart';
import 'celebration.dart';

const Duration overlayShowsFor = Duration(milliseconds: 2500);
const Duration toastShowsFor = Duration(seconds: 2);

const double _overlayCodeySize = 120;
const double _toastCodeySize = 40;
const double _cardMaxWidth = 360;
const double _cardRadius = 24;

/// Keeps the toast above the bottom navigation bar.
const double _toastBottomGap = 96;
const Color _scrim = Color(0x8A000000);

/// A celebration on screen.
class CelebrationHandle {
  CelebrationHandle._();

  OverlayEntry? _entry;

  bool get isShowing => _entry != null;

  /// Takes the celebration away; later calls do nothing.
  void dismiss() {
    final entry = _entry;
    _entry = null;
    entry
      ?..remove()
      ..dispose();
  }
}

abstract final class CelebrationOverlay {
  /// Shows [celebration] above everything, as an overlay entry rather than
  /// a route, so navigation is untouched, and announces its title to screen
  /// readers. An overlay goes after [overlayShowsFor] and a toast after
  /// [toastShowsFor], or on a tap. One with an action (the Finished badge's
  /// "View certificate") stays until the learner acts or closes it, so no
  /// one has to beat a timer to press it; [onAction] runs after it closes.
  static CelebrationHandle show(
    BuildContext context,
    Celebration celebration, {
    VoidCallback? onAction,
  }) {
    final handle = CelebrationHandle._();
    final entry = OverlayEntry(
      builder: (_) => switch (celebration.style) {
        CelebrationStyle.overlay => _OverlayCard(
            celebration: celebration,
            onDismiss: handle.dismiss,
            onAction: onAction,
          ),
        CelebrationStyle.toast =>
          _Toast(celebration: celebration, onDismiss: handle.dismiss),
      },
    );
    handle._entry = entry;
    Overlay.of(context, rootOverlay: true).insert(entry);
    unawaited(SemanticsService.sendAnnouncement(
      View.of(context),
      celebration.title,
      Directionality.of(context),
    ));
    return handle;
  }
}

/// Calls [onDismiss] after [after]; never when [after] is null.
class _AutoDismiss extends StatefulWidget {
  const _AutoDismiss({
    required this.after,
    required this.onDismiss,
    required this.child,
  });

  final Duration? after;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<_AutoDismiss> createState() => _AutoDismissState();
}

class _AutoDismissState extends State<_AutoDismiss> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.after case final after?) {
      _timer = Timer(after, widget.onDismiss);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A solid card in the theme's mid background colour, which every palette's
/// text reaches WCAG AA against (glass over a scrim would not).
class _SolidCard extends StatelessWidget {
  const _SolidCard({required this.padding, required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Material(
      color: palette.bgMid,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_cardRadius),
        side: BorderSide(color: palette.glassBorder),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _OverlayCard extends StatelessWidget {
  const _OverlayCard({
    required this.celebration,
    required this.onDismiss,
    required this.onAction,
  });

  final Celebration celebration;
  final VoidCallback onDismiss;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final waits = celebration.actionLabel != null;
    final card = _AutoDismiss(
      after: waits ? null : overlayShowsFor,
      onDismiss: onDismiss,
      child: GestureDetector(
        key: const ValueKey('celebration-overlay'),
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onDismiss,
        child: ColoredBox(
          color: _scrim,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
                  child: _SolidCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _CodeyAndTitle(title: celebration.title),
                        if (celebration.actionLabel case final label?)
                          _Buttons(
                            actionLabel: label,
                            onDismiss: onDismiss,
                            onAction: onAction,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return waits
        ? _Modal(title: celebration.title, onDismiss: onDismiss, child: card)
        : card;
  }
}

/// An overlay that waits for the learner: it names itself as the current
/// route so screen readers leave the page beneath, takes keyboard focus
/// (the entry sits in the root overlay, outside the page route's focus scope,
/// so `autofocus` alone would not), keeps Tab inside, and closes on Escape.
/// Focus goes back to whatever had it when the overlay goes.
class _Modal extends StatefulWidget {
  const _Modal({
    required this.title,
    required this.onDismiss,
    required this.child,
  });

  final String title;
  final VoidCallback onDismiss;
  final Widget child;

  @override
  State<_Modal> createState() => _ModalState();
}

class _ModalState extends State<_Modal> {
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'celebration-modal');
  final FocusNode _firstFocus = FocusNode(debugLabel: 'celebration-action');
  FocusNode? _previousFocus;

  @override
  void initState() {
    super.initState();
    _previousFocus = FocusManager.instance.primaryFocus;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scope.requestFocus(_firstFocus);
    });
  }

  @override
  void dispose() {
    final previous = _previousFocus;
    _scope.dispose();
    _firstFocus.dispose();
    if (previous != null && previous.context != null) {
      previous.requestFocus();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlockSemantics(
        child: Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.title,
      child: FocusScope(
        node: _scope,
        child: FocusTraversalGroup(
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): widget.onDismiss
            },
            child: _ModalFocus(node: _firstFocus, child: widget.child),
          ),
        ),
      ),
    ));
  }
}

/// Hands the modal's first-focus node down to the action button.
class _ModalFocus extends InheritedWidget {
  const _ModalFocus({required this.node, required super.child});

  final FocusNode node;

  static FocusNode? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ModalFocus>()?.node;

  @override
  bool updateShouldNotify(_ModalFocus old) => node != old.node;
}

class _CodeyAndTitle extends StatelessWidget {
  const _CodeyAndTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Codey(mood: CodeyMood.celebrating, size: _overlayCodeySize),
        const SizedBox(height: 12),
        Text(
          title,
          key: const ValueKey('celebration-title'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.text,
              ),
        ),
      ],
    );
  }
}

class _Buttons extends StatelessWidget {
  const _Buttons({
    required this.actionLabel,
    required this.onDismiss,
    required this.onAction,
  });

  final String actionLabel;
  final VoidCallback onDismiss;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('celebration-action'),
          focusNode: _ModalFocus.maybeOf(context),
          onPressed: () {
            onDismiss();
            onAction?.call();
          },
          child: Text(actionLabel),
        ),
        TextButton(
          key: const ValueKey('celebration-close'),
          onPressed: onDismiss,
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.celebration, required this.onDismiss});

  final Celebration celebration;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return _AutoDismiss(
      after: toastShowsFor,
      onDismiss: onDismiss,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, _toastBottomGap),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
              child: GestureDetector(
                key: const ValueKey('celebration-toast'),
                onTap: onDismiss,
                child: _SolidCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: _ToastRow(title: celebration.title),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ToastRow extends StatelessWidget {
  const _ToastRow({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Codey(mood: CodeyMood.happy, size: _toastCodeySize),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            title,
            key: const ValueKey('celebration-title'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppPalette.of(context).text,
                ),
          ),
        ),
      ],
    );
  }
}
