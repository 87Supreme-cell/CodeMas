import 'package:flutter/material.dart';

import '../../../utils/command.dart';

/// Shows a spinner while [command] runs, an error with a retry button if it
/// failed, and [builder] once it has succeeded.
class LoadStateView extends StatelessWidget {
  const LoadStateView({
    required this.command,
    required this.onRetry,
    required this.builder,
    this.errorMessage = "Couldn't load this. Please try again.",
    super.key,
  });

  final Command<Object?> command;
  final VoidCallback onRetry;
  final WidgetBuilder builder;
  final String errorMessage;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: command,
        builder: (context, _) {
          if (command.error) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(errorMessage, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: onRetry, child: const Text('Retry')),
                  ],
                ),
              ),
            );
          }
          if (!command.completed) {
            return const Center(child: CircularProgressIndicator());
          }
          return builder(context);
        },
      );
}
