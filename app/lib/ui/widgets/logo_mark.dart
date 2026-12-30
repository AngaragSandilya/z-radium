import 'package:flutter/material.dart';

import '../theme.dart';

/// The Z-Radium mark: a ring cut by a diagonal, around a central dot.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 24, this.color = Colors.white});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _MarkPainter(color));
}

/// The mark on its purple tile, as used for the app icon.
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Brand.purple, borderRadius: BorderRadius.circular(size * 0.25)),
        child: LogoMark(size: size * 0.68),
      );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 200;
    final center = Offset(100 * unit, 100 * unit);
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawCircle(
      center,
      66 * unit,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 * unit,
    );
    canvas.drawLine(
      Offset(156 * unit, 34 * unit),
      Offset(44 * unit, 166 * unit),
      Paint()
        ..blendMode = BlendMode.clear
        ..strokeWidth = 22 * unit
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
    canvas.drawCircle(center, 22 * unit, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => oldDelegate.color != color;
}
