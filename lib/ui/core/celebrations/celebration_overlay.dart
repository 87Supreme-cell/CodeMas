import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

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
const Duration _dialogFadeIn = Duration(milliseconds: 150);

/// A celebration on screen.
class CelebrationHandle {
  CelebrationHandle._({required this.isModal});

  /// Whether this is the waiting dialog, which stays until the learner acts.
  final bool isModal;

  VoidCallback? _remove;

  bool get isShowing => _remove != null;

  /// Takes the celebration away; later calls do nothing.
  void dismiss() {
    final remove = _remove;
    _remove = null;
    remove?.call();
  }
}

abstract final class CelebrationOverlay {
  /// Shows [celebration] above everything and announces its title to screen
  /// readers. An overlay goes after [overlayShowsFor] and a toast after
  /// [toastShowsFor], or on a tap; both are overlay entries rather than
  /// routes, so navigation and keyboard focus are untouched. One with an
  /// action (the Finished badge's "View certificate") is a dialog on the root
  /// navigator instead: it takes keyboard focus, keeps Tab inside, and stays
  /// until the learner acts or closes it (Close, Escape or a tap outside), so
  /// no one has to beat a timer. [onAction] runs after it has closed.
  static CelebrationHandle show(
    BuildContext context,
    Celebration celebration, {
    VoidCallback? onAction,
  }) {
    final handle = celebration.actionLabel == null
        ? _insertEntry(context, celebration)
        : _pushDialog(context, celebration, onAction);
    unawaited(SemanticsService.sendAnnouncement(
      View.of(context),
      celebration.title,
      Directionality.of(context),
    ));
    return handle;
  }

  static CelebrationHandle _insertEntry(
    BuildContext context,
    Celebration celebration,
  ) {
    final handle = CelebrationHandle._(isModal: false);
    final entry = OverlayEntry(
      builder: (_) => switch (celebration.style) {
        CelebrationStyle.overlay =>
          _OverlayCard(celebration: celebration, onDismiss: handle.dismiss),
        CelebrationStyle.toast =>
          _Toast(celebration: celebration, onDismiss: handle.dismiss),
      },
    );
    handle._remove = () => entry
      ..remove()
      ..dispose();
    Overlay.of(context, rootOverlay: true).insert(entry);
    return handle;
  }

  static CelebrationHandle _pushDialog(
    BuildContext context,
    Celebration celebration,
    VoidCallback? onAction,
  ) {
    final handle = CelebrationHandle._(isModal: true);
    final route = RawDialogRoute<bool>(
      barrierDismissible: true,
      barrierLabel: 'Close',
      barrierColor: _scrim,
      traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
      transitionDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _dialogFadeIn,
      pageBuilder: (_, __, ___) => _WaitingCard(celebration: celebration),
    );
    handle._remove = () {
      if (route.isActive) route.navigator?.removeRoute(route);
    };
    unawaited(
        Navigator.of(context, rootNavigator: true).push(route).then((chose) {
      handle._remove = null;
      if (chose ?? false) onAction?.call();
    }));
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
  const _OverlayCard({required this.celebration, required this.onDismiss});

  final Celebration celebration;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return _AutoDismiss(
      after: overlayShowsFor,
      onDismiss: onDismiss,
      child: GestureDetector(
        key: const ValueKey('celebration-overlay'),
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: onDismiss,
        child: ColoredBox(
          color: _scrim,
          child: _CenteredCard(
            child: _CodeyAndTitle(title: celebration.title),
          ),
        ),
      ),
    );
  }
}

/// The waiting celebration's content inside its dialog route. The route
/// scopes semantics, traps focus and closes on Escape or a tap outside; this
/// node is the dialog screen readers meet, named by the title.
class _WaitingCard extends StatelessWidget {
  const _WaitingCard({required this.celebration});

  final Celebration celebration;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const ValueKey('celebration-overlay'),
      role: SemanticsRole.dialog,
      namesRoute: true,
      label: celebration.title,
      explicitChildNodes: true,
      child: _CenteredCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CodeyAndTitle(title: celebration.title),
            _Buttons(actionLabel: celebration.actionLabel ?? ''),
          ],
        ),
      ),
    );
  }
}

/// The solid card, centred and at most [_cardMaxWidth] wide.
class _CenteredCard extends StatelessWidget {
  const _CenteredCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _cardMaxWidth),
            child: _SolidCard(padding: const EdgeInsets.all(24), child: child),
          ),
        ),
      ),
    );
  }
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

/// View certificate (focused first) closes the dialog choosing the action;
/// Close closes it without.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.actionLabel});

  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 20),
        FilledButton(
          key: const ValueKey('celebration-action'),
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(actionLabel),
        ),
        TextButton(
          key: const ValueKey('celebration-close'),
          onPressed: () => Navigator.of(context).pop(false),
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
