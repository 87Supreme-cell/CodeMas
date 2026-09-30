import 'package:flutter/material.dart';

import '../../../domain/models/code_lines.dart';
import '../../core/themes/app_palette.dart';
import '../../core/ui/pill_chip.dart';
import '../../teacher/widgets/code_lines_view.dart';

/// Shown, with Retry, when a project's files can't be fetched.
const String projectLoadError =
    "Couldn't load this project. Check your connection.";

const double _viewerHeightFactor = 0.9;

/// Opens [text] read-only, with line numbers, in a sheet.
Future<void> showFileViewer(
  BuildContext context, {
  required String path,
  required String text,
  bool isDriver = false,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: _viewerHeightFactor,
        child: FileViewer(path: path, text: text, isDriver: isDriver),
      ),
    );

/// One project file in the lesson code font and card style. Like the
/// lesson's code card, it is inert text: nothing runs it.
class FileViewer extends StatelessWidget {
  const FileViewer({
    required this.path,
    required this.text,
    this.isDriver = false,
    super.key,
  });

  final String path;
  final String text;
  final bool isDriver;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(path,
                      style: Theme.of(context).textTheme.titleMedium),
                ),
                IconButton(
                  key: const ValueKey('close-file'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            if (isDriver) ...[
              const WrittenForTourLabel(),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('file-viewer'),
                child: CodeLinesView(lines: codeLines(text)),
              ),
            ),
          ],
        ),
      );
}

/// On a driver file: CodeMas wrote it, and this app's licence covers it.
class WrittenForTourLabel extends StatelessWidget {
  const WrittenForTourLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PillChip(
          key: const ValueKey('written-for-tour'),
          label: 'Written for this tour',
          icon: Icons.edit_note,
          foreground: palette.chipFg,
          background: palette.chipBg,
        ),
        const SizedBox(height: 4),
        Text(
          "CodeMas wrote this file to run the project for the tour. It is "
          "covered by CodeMas's licence, not the project's.",
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: palette.muted),
        ),
      ],
    );
  }
}
