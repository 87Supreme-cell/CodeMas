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
      child: ReadingGoodCodeApp(router: buildRouter()),
    ),
  );
}

class ReadingGoodCodeApp extends StatelessWidget {
  const ReadingGoodCodeApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: 'Reading Good Code',
        theme: AppTheme.build(context.watch<ThemeViewModel>().choice),
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        builder: (context, child) =>
            ThemedBackground(child: child ?? const SizedBox.shrink()),
      );
}
