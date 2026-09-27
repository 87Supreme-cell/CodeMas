import 'dart:ui';

import 'package:flutter/material.dart';

import '../themes/app_palette.dart';

const double _blobBlurSigma = 70;
const double _gridSpacing = 28;

/// The gradient and soft colour shapes that sit behind every screen. The
/// glass panels blur these, which is what makes them read as glass.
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
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: _blobBlurSigma,
            sigmaY: _blobBlurSigma,
          ),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
      );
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
