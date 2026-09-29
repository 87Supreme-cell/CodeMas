import 'package:flutter/material.dart';

import '../../../utils/command.dart';

/// Shows a spinner while [command] runs for the first time, an error with a
/// retry button if it failed, and [builder] once it has succeeded.
///
/// A reload (running again after a success) keeps showing [builder], so the
/// screen doesn't flash a spinner or lose its scroll position; the new data
/// replaces the old when it arrives. After an error, a retry shows the
/// spinner again. So a view model must keep its old data until the new
/// data is ready, rather than clearing it when a reload starts.
class LoadStateView extends StatefulWidget {
  const LoadStateView({
    required this.command,
    required this.onRetry,
    required this.builder,
    this.errorMessage = "Couldn't load this. Please try again.",
    super.key,
  });

  final Command<Object?> command;

  /// Retries the load, or null when a retry couldn't help (e.g. the lesson
  /// simply has no tutor session): the error view then hides the button.
  final VoidCallback? onRetry;
  final WidgetBuilder builder;
  final String errorMessage;

  @override
  State<LoadStateView> createState() => _LoadStateViewState();
}

class _LoadStateViewState extends State<LoadStateView> {
  /// Whether [LoadStateView.builder]'s content is on screen, so a reload
  /// can keep it there.
  bool _showingContent = false;

  @override
  void didUpdateWidget(LoadStateView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.command != widget.command) _showingContent = false;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.command,
        builder: (context, _) {
          final command = widget.command;
          if (command.error) {
            _showingContent = false;
            final onRetry = widget.onRetry;
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(widget.errorMessage, textAlign: TextAlign.center),
                    if (onRetry != null) ...[
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          if (command.completed) _showingContent = true;
          if (!_showingContent) {
            return const Center(child: CircularProgressIndicator());
          }
          return widget.builder(context);
        },
      );
}
