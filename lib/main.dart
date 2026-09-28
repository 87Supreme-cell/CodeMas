import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'config/dependencies.dart';
import 'routing/router.dart';
import 'ui/core/themes/app_theme.dart';
import 'ui/core/ui/themed_background.dart';
import 'ui/core/view_models/session_viewmodel.dart';
import 'ui/core/view_models/theme_viewmodel.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The bundled code font's license must ship with the app (SIL OFL 1.1).
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['JetBrains Mono'],
      await rootBundle.loadString('assets/fonts/OFL.txt'),
    );
  });
  final preferences = await SharedPreferences.getInstance();
  runApp(
    MultiProvider(
      providers: providersLocal(preferences: preferences),
      child: const ReadingGoodCodeApp(),
    ),
  );
}

class ReadingGoodCodeApp extends StatefulWidget {
  const ReadingGoodCodeApp({super.key});

  @override
  State<ReadingGoodCodeApp> createState() => _ReadingGoodCodeAppState();
}

class _ReadingGoodCodeAppState extends State<ReadingGoodCodeApp> {
  // Built once, the first time the saved language has loaded. Route builders
  // read `session.language` only when they first build a screen, and
  // go_router doesn't re-run them when the session notifies at the same
  // location, so building earlier would leave a deep-linked screen (or a web
  // reload) without the learner's language for good.
  GoRouter? _router;

  @override
  void dispose() {
    _router?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionViewModel>();
    final theme = AppTheme.build(context.watch<ThemeViewModel>().choice);
    if (!session.isLoaded) {
      return MaterialApp(
        title: _title,
        theme: theme,
        debugShowCheckedModeBanner: false,
        // `builder` only, no `home`: a Navigator here would consume (and
        // reject) the deep-linked initial route before the router exists.
        builder: (context, _) => const ThemedBackground(
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return MaterialApp.router(
      title: _title,
      theme: theme,
      routerConfig: _router ??= buildRouter(session: session),
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          ThemedBackground(child: child ?? const SizedBox.shrink()),
    );
  }
}

const _title = 'Reading Good Code';
