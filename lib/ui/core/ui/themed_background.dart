import 'package:flutter/material.dart';

import '../themes/app_palette.dart';

const double _blobBlurSigma = 70;
const double _gridSpacing = 28;

/// The gradient and soft colour shapes that sit behind every screen. The
/// glass panels' tint lets these show through, which is what makes them
/// read as glass.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.7, -1),
          radius: 1.5,
          colors: [palette.bgTop, palette.bgMid, palette.bgBottom],
          stops: const [0, 0.5, 1],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: IgnorePointer(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (palette.gridLine case final line?)
                    CustomPaint(painter: _GridPainter(line)),
                  _Blob(
                    color: palette.blobA,
                    alignment: const Alignment(-1.4, -0.55),
                    size: 300,
                  ),
                  _Blob(
                    color: palette.blobB,
                    alignment: const Alignment(1.5, 0.35),
                    size: 280,
                  ),
                ],
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.color,
    required this.alignment,
    required this.size,
  });

  final Color color;
  final Alignment alignment;
  final double size;

  @override
  Widget build(BuildContext context) => Align(
        alignment: alignment,
        child: SizedBox.square(
          dimension: size,
          child: CustomPaint(painter: _BlobPainter(color)),
        ),
      );
}

/// A circle of [color] as if blurred by [_blobBlurSigma], drawn as a
/// radial gradient instead of an image filter. A filter on the background
/// is re-applied on every frame anything on screen moves; a gradient costs
/// nothing extra. The stops follow a Gaussian-blurred disc's edge: about
/// 84% of full strength one sigma inside the edge, 50% at the edge, 16% one
/// sigma outside, fading out by three sigma.
///
/// It paints well beyond its own box on purpose, as the blur did: the box
/// is the circle before blurring, and the glow is the soft edge around it.
class _BlobPainter extends CustomPainter {
  const _BlobPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final extent = radius + 3 * _blobBlurSigma;
    Color at(double strength) => color.withValues(alpha: color.a * strength);
    final center = size.center(Offset.zero);
    canvas.drawCircle(
      center,
      extent,
      Paint()
        ..shader = RadialGradient(
          colors: [at(1), at(0.84), at(0.5), at(0.16), at(0)],
          stops: [
            0,
            (radius - _blobBlurSigma).clamp(0, extent) / extent,
            radius / extent,
            (radius + _blobBlurSigma) / extent,
            1,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: extent)),
    );
  }

  @override
  bool shouldRepaint(_BlobPainter oldDelegate) => oldDelegate.color != color;
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += _gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += _gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.color != color;
}
