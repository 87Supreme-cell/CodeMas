import 'dart:async';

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
import 'ui/splash/splash_view.dart';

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
  const ReadingGoodCodeApp({this.minSplash = minSplashDuration, super.key});

  /// The shortest time the splash stays up; tests pass zero to skip it.
  final Duration minSplash;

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

  /// The splash has been up for [ReadingGoodCodeApp.minSplash]. On its own
  /// this does not start the fade: if the session was still loading when
  /// this became true, the router app (and its `AnimatedOpacity`) hasn't
  /// built even once yet, so there is nothing to animate from.
  late bool _splashTimeUp = widget.minSplash == Duration.zero;

  /// The router app has painted the splash fully opaque and [_splashTimeUp]
  /// is true: the fade may now animate from opaque to transparent. (An
  /// `AnimatedOpacity` built already at its target opacity does not animate
  /// on that first build, which is why this is a separate flag rather than
  /// reusing [_splashTimeUp] directly — see `_maybeStartFade`.)
  bool _splashFading = false;

  /// A fade start has already been scheduled; guards against scheduling it
  /// again on every rebuild while it's pending.
  bool _fadeScheduled = false;

  /// The fade has finished; the splash leaves the tree (its spinner would
  /// otherwise keep animating under the app). Assigned eagerly in
  /// `initState`, not as a `late` field initialized from `_splashTimeUp`: a
  /// `late` initializer only runs on first *read*, which for this field is
  /// the router branch's first build — by then, if the session took longer
  /// to load than [ReadingGoodCodeApp.minSplash], [_splashTimeUp] would
  /// already be true, making this seem "already gone" before the splash (or
  /// its fade) ever had a chance to show in the router branch at all.
  bool _splashGone = false;

  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    _splashGone = _splashTimeUp;
    if (!_splashTimeUp) {
      _splashTimer = Timer(
        widget.minSplash,
        () => setState(() => _splashTimeUp = true),
      );
    }
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    _router?.dispose();
    super.dispose();
  }

  /// Once the router app has painted the splash at full opacity and
  /// [_splashTimeUp] is true, starts the fade on the following frame — never
  /// on the very same build, so an `AnimatedOpacity` that's mounting for the
  /// first time (because the session just finished loading) always gets a
  /// real, already-opaque frame to animate away from instead of appearing
  /// already at its target opacity.
  void _maybeStartFade() {
    if (!_splashTimeUp || _splashFading || _fadeScheduled) return;
    _fadeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _splashFading = true);
    });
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
        builder: (context, _) => const SplashView(key: ValueKey('splash')),
      );
    }
    // This build paints the splash at its current opacity first; only after
    // that is on screen do we ask for the fade to start (see
    // `_maybeStartFade`), so an `AnimatedOpacity` that is mounting for the
    // first time — because the session just finished loading — always gets
    // an opaque frame to animate away from.
    if (!_splashGone) _maybeStartFade();
    return MaterialApp.router(
      title: _title,
      theme: theme,
      routerConfig: _router ??= buildRouter(session: session),
      debugShowCheckedModeBanner: false,
      // The splash stays on top of the app until both the session has
      // loaded and its minimum time is up, then fades. The app is always
      // the Stack's first child, so removing the splash never rebuilds the
      // router's screens.
      builder: (context, child) => Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              excluding: !_splashTimeUp,
              child: ThemedBackground(child: child ?? const SizedBox.shrink()),
            ),
          ),
          if (!_splashGone)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _splashFading,
                child: AnimatedOpacity(
                  opacity: _splashFading ? 0 : 1,
                  duration: splashFadeDuration,
                  onEnd: () => setState(() => _splashGone = true),
                  child: const SplashView(key: ValueKey('splash')),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

const _title = 'CodeMas';
