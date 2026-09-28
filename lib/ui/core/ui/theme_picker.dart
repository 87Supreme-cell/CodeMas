import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/theme_choice.dart';
import '../themes/app_palette.dart';
import '../view_models/theme_viewmodel.dart';

const double _swatchSize = 28;

/// App-bar button that opens the theme picker.
class ThemePickerButton extends StatelessWidget {
  const ThemePickerButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        key: const ValueKey('theme-picker'),
        tooltip: 'Change theme',
        icon: const Icon(Icons.palette_outlined),
        onPressed: () => showThemePicker(context),
      );
}

/// Opens the theme picker as a bottom sheet.
Future<void> showThemePicker(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => ChangeNotifierProvider.value(
        value: context.read<ThemeViewModel>(),
        child: const ThemePickerSheet(),
      ),
    );

/// The four themes, each shown with a swatch of its own colours.
class ThemePickerSheet extends StatelessWidget {
  const ThemePickerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ThemeViewModel>();
    final palette = AppPalette.of(context);

    // Scrolls so the list still fits on short screens, e.g. in landscape.
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Theme',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 12),
            for (final choice in ThemeChoice.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ThemeOption(
                  choice: choice,
                  isSelected: choice == viewModel.choice,
                  palette: palette,
                  onTap: () => viewModel.select(choice),
                ),
              ),
            if (viewModel.saveFailed)
              Text(
                "Your theme couldn't be saved; it will reset when the app "
                'restarts.',
                style: TextStyle(color: palette.incorrect),
              ),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.choice,
    required this.isSelected,
    required this.palette,
    required this.onTap,
  });

  final ThemeChoice choice;
  final bool isSelected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final swatch = AppPalette.forChoice(choice);
    final foreground = isSelected ? palette.onPick : palette.text;

    return Semantics(
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      child: Material(
        color: isSelected ? palette.pick : palette.choiceBg,
        shape: StadiumBorder(side: BorderSide(color: palette.glassBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('theme-option-${choice.name}'),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  _Swatch(first: swatch.bgMid, second: swatch.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      choice.label,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isSelected) Icon(Icons.check, color: foreground),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A circle split diagonally between a theme's background and action colour.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.first, required this.second});

  final Color first;
  final Color second;

  @override
  Widget build(BuildContext context) => Container(
        width: _swatchSize,
        height: _swatchSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: AppPalette.of(context).glassBorder),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [first, first, second, second],
            stops: const [0, 0.5, 0.5, 1],
          ),
        ),
      );
}
