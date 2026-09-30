import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../themes/app_palette.dart';
import '../themes/app_theme.dart';

/// What CODEy's face shows.
enum CodeyMood { idle, happy, celebrating }

/// Height over width: the room above the head holds the antenna, the hop
/// and the confetti.
const double codeyAspect = 1.4;

const Duration codeyBlinkEvery = Duration(seconds: 3);
const Duration codeyBlinkLength = Duration(milliseconds: 160);

/// Half a cursor blink (on this long, then off this long): 1 Hz.
const Duration codeyCursorFlip = Duration(milliseconds: 500);

/// One celebration: hops, a wave and confetti, then CODEy rests.
const Duration codeyCelebrateLength = Duration(milliseconds: 2400);

const double _defaultSize = 64;
const double _wcagAaText = 4.5;
const double _lightShellLuminance = 0.5;
const int _confettiPieces = 12;
const Color _screenColor = Color(0xFF11141C);
const Color _darkInk = Color(0xFF1B1F2A);
const Color _white = Color(0xFFFFFFFF);

/// The WCAG contrast ratio between two opaque colours.
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (light, dark) = la > lb ? (la, lb) : (lb, la);
  return (light + 0.05) / (dark + 0.05);
}

/// CODEy's colours in one theme.
@immutable
class CodeyColors {
  const CodeyColors({
    required this.shell,
    required this.outline,
    required this.screen,
    required this.face,
    required this.light,
    required this.confetti,
  });

  factory CodeyColors.of(AppPalette palette) {
    final face = [palette.accent, palette.correct, palette.bgTop].firstWhere(
      (color) => contrastRatio(color, _screenColor) >= _wcagAaText,
      orElse: () => _white,
    );
    return CodeyColors(
      shell: palette.codeBg,
      outline: palette.codeBg.computeLuminance() > _lightShellLuminance
          ? _darkInk
          : palette.muted,
      screen: _screenColor,
      face: face,
      light: palette.accent,
      confetti: List.unmodifiable(
        [palette.accent, face, palette.correct, palette.incorrect],
      ),
    );
  }

  /// Head and body: the theme's code background.
  final Color shell;

  /// Dark on a light shell, the theme's muted text on a dark one, so the
  /// shape shows on every background.
  final Color outline;

  /// Always dark, like a terminal.
  final Color screen;

  /// Eyes, cursor and text: the first of the accent, the "correct" blue and
  /// the top background colour that reaches WCAG AA on [screen].
  final Color face;

  /// The antenna bulb and the light on the body.
  final Color light;
  final List<Color> confetti;

  @override
  bool operator ==(Object other) =>
      other is CodeyColors &&
      other.shell == shell &&
      other.outline == outline &&
      other.screen == screen &&
      other.face == face &&
      other.light == light &&
      listEquals(other.confetti, confetti);

  @override
  int get hashCode => Object.hash(
      shell, outline, screen, face, light, Object.hashAll(confetti));
}

/// What CODEy is doing at one moment.
@immutable
class CodeyPose {
  const CodeyPose({
    required this.mood,
    required this.progress,
    required this.cursorOn,
  });

  final CodeyMood mood;

  /// 0 to 1 through the current motion: a blink when idle, the celebration
  /// when celebrating. 0 is the still pose.
  final double progress;

  /// Whether the idle cursor is showing.
  final bool cursorOn;

  @override
  bool operator ==(Object other) =>
      other is CodeyPose &&
      other.mood == mood &&
      other.progress == progress &&
      other.cursorOn == cursorOn;

  @override
  int get hashCode => Object.hash(mood, progress, cursorOn);
}

/// The pose a [Codey]'s [CustomPaint] is drawing, for tests.
@visibleForTesting
CodeyPose codeyPoseOf(CustomPaint paint) =>
    (paint.painter! as _CodeyPainter).pose;

/// CODEy: a small monitor on a body, with an antenna. Idle, it blinks and
/// its cursor blinks; happy, it has arc eyes and types `> nice`;
/// celebrating, it hops, waves and throws confetti once. With reduced motion
/// it holds the still pose for its mood.
class Codey extends StatefulWidget {
  const Codey({required this.mood, this.size = _defaultSize, super.key});

  final CodeyMood mood;

  /// The width in logical pixels; the height is [codeyAspect] times it.
  final double size;

  @override
  State<Codey> createState() => _CodeyState();
}

class _CodeyState extends State<Codey> with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(vsync: this)
    ..addStatusListener(_restWhenDone);
  Timer? _blinkTimer;
  Timer? _cursorTimer;
  bool _cursorOn = true;
  bool? _stillPose;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.disableAnimationsOf(context);
    if (still == _stillPose) return;
    _stillPose = still;
    _start();
  }

  @override
  void didUpdateWidget(Codey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mood != widget.mood) _start();
  }

  /// Stops what was playing and starts the current mood's motion; nothing
  /// at all with reduced motion.
  void _start() {
    _blinkTimer?.cancel();
    _cursorTimer?.cancel();
    _motion
      ..stop()
      ..value = 0;
    _cursorOn = true;
    if (_stillPose ?? false) return;
    switch (widget.mood) {
      case CodeyMood.idle:
        _blinkTimer =
            Timer.periodic(codeyBlinkEvery, (_) => _play(codeyBlinkLength));
        _cursorTimer = Timer.periodic(
          codeyCursorFlip,
          (_) => setState(() => _cursorOn = !_cursorOn),
        );
      case CodeyMood.happy:
        break;
      case CodeyMood.celebrating:
        _play(codeyCelebrateLength);
    }
  }

  void _play(Duration length) {
    _motion.duration = length;
    _motion.forward(from: 0);
  }

  /// A finished motion goes back to the still pose.
  void _restWhenDone(AnimationStatus status) {
    if (status == AnimationStatus.completed) _motion.value = 0;
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _cursorTimer?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = CodeyColors.of(AppPalette.of(context));
    return Semantics(
      image: true,
      label: 'CODEy, ${widget.mood.name}',
      child: AnimatedBuilder(
        animation: _motion,
        builder: (context, _) => CustomPaint(
          size: Size(widget.size, widget.size * codeyAspect),
          painter: _CodeyPainter(
            pose: CodeyPose(
              mood: widget.mood,
              progress: _motion.value,
              cursorOn: _cursorOn,
            ),
            colors: colors,
          ),
        ),
      ),
    );
  }
}

// The painter's unit box: CODEy is drawn in a square `s` wide, with the
// antenna at the top and the feet at `s`; the extra `s * (codeyAspect - 1)`
// above it is headroom for hops and confetti. Every `_k...` below is a
// fraction of `s` (x from the left edge, y from the top of the square), so
// the drawing scales to any size.

// Stroke widths.
const double _kArmStroke = 0.045;
const double _kOutlineStroke = 0.035;
const double _kAntennaStroke = 0.03;
const double _kEyeArcStroke = 0.03;

// Antenna.
const double _kAntennaX = 0.5;
const double _kBulbY = 0.04;
const double _kBulbRadius = 0.04;
const double _kAntennaBaseY = 0.12;

// Head and screen.
const double _kHeadLeft = 0.1;
const double _kHeadTop = 0.12;
const double _kHeadRight = 0.9;
const double _kHeadBottom = 0.62;
const double _kHeadRadius = 0.1;
const double _kScreenLeft = 0.17;
const double _kScreenTop = 0.19;
const double _kScreenRight = 0.83;
const double _kScreenBottom = 0.55;
const double _kScreenRadius = 0.05;

// Body, neck and light.
const double _kBodyLeft = 0.26;
const double _kBodyTop = 0.67;
const double _kBodyRight = 0.74;
const double _kBodyBottom = 0.98;
const double _kBodyRadius = 0.07;
const double _kNeckLeft = 0.44;
const double _kNeckTop = 0.6;
const double _kNeckRight = 0.56;
const double _kNeckBottom = 0.68;
const double _kBodyLightY = 0.8;
const double _kBodyLightRadius = 0.045;

// Arms.
const double _kShoulderY = 0.74;
const double _kLeftHandX = 0.13;
const double _kLeftHandY = 0.9;
const double _kArmLength = 0.17;
const double _kArmHangAngle = 0.95;
const double _kWaveCenterAngle = -0.9;
const double _kWaveSwing = 0.45;
const int _kWaveCount = 3;

// Face, as fractions of the screen rectangle.
const double _kEyeY = 0.4;
const double _kLeftEyeX = 0.3;
const double _kRightEyeX = 0.7;

// Idle eyes and cursor.
const double _kBlockEyeWidth = 0.09;
const double _kBlockEyeHeight = 0.13;
const double _kBlinkSquash = 0.85;
const double _kCursorWidth = 0.14;
const double _kCursorHeight = 0.03;
const double _kCursorInset = 0.07;

// Happy eyes and text.
const double _kArcEyeWidth = 0.12;
const double _kArcEyeHeight = 0.1;
const double _kArcEyeDrop = 0.03;
const double _kNiceTextInset = 0.09;
const double _kNiceTextSize = 0.11;

// Celebrating prompt and popper.
const double _kPromptX = 0.22;
const double _kPromptSize = 0.16;
const double _kPopperBitRadius = 0.02;
const List<Offset> _kPopperCone = [
  Offset(0.42, 0.82),
  Offset(0.62, 0.22),
  Offset(0.84, 0.44),
];
const List<Offset> _kPopperBits = [
  Offset(0.78, 0.14),
  Offset(0.9, 0.3),
  Offset(0.68, 0.08),
];

// Hop and confetti.
const double _kHopHeight = 0.08;
const int _kHopCount = 4;
const double _kConfettiReach = 0.5;
const double _kConfettiFall = 0.3;
const double _kConfettiFan = 0.24;
const double _kConfettiWidth = 0.045;
const double _kConfettiHeight = 0.025;
const double _kConfettiTurns = 6;
const double _kConfettiTwist = 0.7;

/// Draws CODEy in a box `s` wide and `s * codeyAspect` tall (see the unit box
/// note above).
class _CodeyPainter extends CustomPainter {
  _CodeyPainter({required this.pose, required this.colors});

  final CodeyPose pose;
  final CodeyColors colors;

  CodeyMood get _mood => pose.mood;
  double get _t => pose.progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final headroom = size.height - s;
    final lift = _mood == CodeyMood.celebrating ? _hopHeight(_t) * s : 0.0;
    canvas
      ..save()
      ..translate(0, headroom - lift);
    _paintBody(canvas, s);
    final screen = _paintHead(canvas, s);
    _paintFace(canvas, screen, s);
    canvas.restore();
    if (_mood == CodeyMood.celebrating) _paintConfetti(canvas, s, headroom);
  }

  /// Hops that shrink to nothing as the celebration ends.
  static double _hopHeight(double t) =>
      _kHopHeight * math.sin(t * math.pi * _kHopCount).abs() * (1 - t);

  Paint _fill(Color color) => Paint()..color = color;

  Paint _stroke(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round;

  void _paintBody(Canvas canvas, double s) {
    _paintArms(canvas, s);
    canvas.drawRect(
      Rect.fromLTRB(
        s * _kNeckLeft,
        s * _kNeckTop,
        s * _kNeckRight,
        s * _kNeckBottom,
      ),
      _fill(colors.outline),
    );
    final body = RRect.fromLTRBR(
      s * _kBodyLeft,
      s * _kBodyTop,
      s * _kBodyRight,
      s * _kBodyBottom,
      Radius.circular(s * _kBodyRadius),
    );
    canvas
      ..drawRRect(body, _fill(colors.shell))
      ..drawRRect(body, _stroke(colors.outline, s * _kOutlineStroke))
      ..drawCircle(
        Offset(s * 0.5, s * _kBodyLightY),
        s * _kBodyLightRadius,
        _fill(colors.light),
      );
  }

  void _paintArms(Canvas canvas, double s) {
    final arm = _stroke(colors.outline, s * _kArmStroke);
    canvas.drawLine(
      Offset(s * _kBodyLeft, s * _kShoulderY),
      Offset(s * _kLeftHandX, s * _kLeftHandY),
      arm,
    );
    // The right arm hangs down, or waves up high when celebrating.
    final angle = _mood == CodeyMood.celebrating
        ? _kWaveCenterAngle +
            _kWaveSwing * math.sin(_t * math.pi * 2 * _kWaveCount)
        : _kArmHangAngle;
    final shoulder = Offset(s * _kBodyRight, s * _kShoulderY);
    canvas.drawLine(
      shoulder,
      shoulder + Offset(math.cos(angle), math.sin(angle)) * (s * _kArmLength),
      arm,
    );
  }

  /// The antenna and the head; returns the screen's rectangle.
  Rect _paintHead(Canvas canvas, double s) {
    canvas
      ..drawLine(
        Offset(s * _kAntennaX, s * _kBulbY),
        Offset(s * _kAntennaX, s * _kAntennaBaseY),
        _stroke(colors.outline, s * _kAntennaStroke),
      )
      ..drawCircle(
        Offset(s * _kAntennaX, s * _kBulbY),
        s * _kBulbRadius,
        _fill(colors.light),
      );
    final head = RRect.fromLTRBR(
      s * _kHeadLeft,
      s * _kHeadTop,
      s * _kHeadRight,
      s * _kHeadBottom,
      Radius.circular(s * _kHeadRadius),
    );
    canvas
      ..drawRRect(head, _fill(colors.shell))
      ..drawRRect(head, _stroke(colors.outline, s * _kOutlineStroke));
    final screen = Rect.fromLTRB(
      s * _kScreenLeft,
      s * _kScreenTop,
      s * _kScreenRight,
      s * _kScreenBottom,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(screen, Radius.circular(s * _kScreenRadius)),
      _fill(colors.screen),
    );
    return screen;
  }

  void _paintFace(Canvas canvas, Rect screen, double s) {
    final eyeY = screen.top + screen.height * _kEyeY;
    final eyes = [
      Offset(screen.left + screen.width * _kLeftEyeX, eyeY),
      Offset(screen.left + screen.width * _kRightEyeX, eyeY),
    ];
    switch (_mood) {
      case CodeyMood.idle:
        _paintIdleFace(canvas, screen, eyes, s);
      case CodeyMood.happy:
        _paintHappyFace(canvas, screen, eyes, s);
      case CodeyMood.celebrating:
        _text(
          canvas,
          '>',
          Offset(screen.left + screen.width * _kPromptX, screen.center.dy),
          s * _kPromptSize,
        );
        _paintPopper(canvas, screen, s);
    }
  }

  /// Cursor-block eyes that squash together for a blink, over a cursor.
  void _paintIdleFace(Canvas canvas, Rect screen, List<Offset> eyes, double s) {
    final squash = math.sin(_t * math.pi);
    for (final eye in eyes) {
      canvas.drawRect(
        Rect.fromCenter(
          center: eye,
          width: s * _kBlockEyeWidth,
          height: s * _kBlockEyeHeight * (1 - _kBlinkSquash * squash),
        ),
        _fill(colors.face),
      );
    }
    if (!pose.cursorOn) return;
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(screen.center.dx, screen.bottom - s * _kCursorInset),
        width: s * _kCursorWidth,
        height: s * _kCursorHeight,
      ),
      _fill(colors.face),
    );
  }

  /// Upward arc eyes and `> nice`.
  void _paintHappyFace(
      Canvas canvas, Rect screen, List<Offset> eyes, double s) {
    for (final eye in eyes) {
      canvas.drawArc(
        Rect.fromCenter(
          center: eye + Offset(0, s * _kArcEyeDrop),
          width: s * _kArcEyeWidth,
          height: s * _kArcEyeHeight,
        ),
        math.pi,
        math.pi,
        false,
        _stroke(colors.face, s * _kEyeArcStroke),
      );
    }
    _text(
      canvas,
      '> nice',
      Offset(screen.center.dx, screen.bottom - s * _kNiceTextInset),
      s * _kNiceTextSize,
    );
  }

  /// A party popper from shapes: a cone and three bits of paper at its
  /// mouth.
  void _paintPopper(Canvas canvas, Rect screen, double s) {
    Offset at(Offset unit) => Offset(
          screen.left + screen.width * unit.dx,
          screen.top + screen.height * unit.dy,
        );
    canvas.drawPath(
      Path()..addPolygon(_kPopperCone.map(at).toList(), true),
      _fill(colors.face),
    );
    for (final (index, bit) in _kPopperBits.indexed) {
      canvas.drawCircle(
        at(bit),
        s * _kPopperBitRadius,
        _fill(colors.confetti[(index + 2) % colors.confetti.length]),
      );
    }
  }

  /// Twelve pieces that burst up from the antenna, fall a little and fade.
  void _paintConfetti(Canvas canvas, double s, double headroom) {
    if (_t <= 0 || _t >= 1) return;
    final origin = Offset(s * _kAntennaX, headroom);
    final spread = Curves.easeOut.transform(_t);
    for (var i = 0; i < _confettiPieces; i++) {
      final angle =
          -math.pi / 2 + (i - (_confettiPieces - 1) / 2) * _kConfettiFan;
      final at = origin +
          Offset(math.cos(angle), math.sin(angle)) *
              (s * _kConfettiReach * spread) +
          Offset(0, s * _kConfettiFall * _t * _t);
      final color =
          colors.confetti[i % colors.confetti.length].withValues(alpha: 1 - _t);
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(i * _kConfettiTwist + _t * _kConfettiTurns)
        ..drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: s * _kConfettiWidth,
            height: s * _kConfettiHeight,
          ),
          _fill(color),
        )
        ..restore();
    }
  }

  void _text(Canvas canvas, String text, Offset center, double fontSize) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: colors.face,
          fontSize: fontSize,
          fontFamily: codeFontFamily,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
        canvas, center - Offset(painter.width / 2, painter.height / 2));
    painter.dispose();
  }

  @override
  bool shouldRepaint(_CodeyPainter oldDelegate) =>
      oldDelegate.pose != pose || oldDelegate.colors != colors;
}
