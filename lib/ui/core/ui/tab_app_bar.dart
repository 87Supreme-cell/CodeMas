import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../view_models/session_viewmodel.dart';
import 'theme_picker.dart';

const double _chipSlotWidth = 160;

/// The app bar for a tab's top screen: language chip on the left, title,
/// then the app-wide actions.
class TabAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TabAppBar({required this.title, super.key});

  final String title;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
        automaticallyImplyLeading: false,
        leadingWidth: _chipSlotWidth,
        leading: const Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: EdgeInsets.only(left: 12),
            child: LanguageChip(),
          ),
        ),
        title: Text(title),
        actions: const [ThemePickerButton()],
      );
}

/// Shows the chosen language; tapping it goes back to the home page to
/// pick another.
class LanguageChip extends StatelessWidget {
  const LanguageChip({super.key});

  @override
  Widget build(BuildContext context) {
    final language = context.watch<SessionViewModel>().language;
    return ActionChip(
      key: const ValueKey('language-chip'),
      avatar: const Icon(Icons.code, size: 18),
      label: Text(
        language?.label ?? 'Pick a language',
        overflow: TextOverflow.ellipsis,
      ),
      tooltip: 'Change language',
      onPressed: () => context.go(Routes.home),
    );
  }
}
