import 'package:flutter/material.dart';

import '../../../domain/models/lesson.dart';
import '../themes/app_palette.dart';

/// A lesson or guide section: its title, paragraphs and checklist items,
/// then [code] for code sections. The caller decides how code behaves.
class SectionView extends StatelessWidget {
  const SectionView({required this.section, this.code, super.key});

  final Section section;
  final Widget? code;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            section.title,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        for (final paragraph in section.body.split('\n\n'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              paragraph,
              style: textTheme.bodyLarge?.copyWith(height: 1.5),
            ),
          ),
        if (section.items case final items?)
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.check, size: 20, color: palette.accent),
                  const SizedBox(width: 10),
                  Expanded(child: Text(item, style: textTheme.bodyMedium)),
                ],
              ),
            ),
        if (code case final code?) code,
      ],
    );
  }
}
