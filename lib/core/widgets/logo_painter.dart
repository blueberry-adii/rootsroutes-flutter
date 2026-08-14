import 'package:flutter/material.dart';

class LogoPainter extends CustomPainter {
  final Color color;

  const LogoPainter({this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final width = size.width;
    final height = size.height;

    // Draw winding "Route" path (S-curve)
    final path = Path()
      ..moveTo(width * 0.2, height * 0.8)
      ..cubicTo(
        width * 0.4, height * 0.8,
        width * 0.3, height * 0.2,
        width * 0.6, height * 0.2,
      )
      ..cubicTo(
        width * 0.8, height * 0.2,
        width * 0.7, height * 0.6,
        width * 0.8, height * 0.6,
      );

    canvas.drawPath(path, paint);

    // Draw sprouting "Roots" leaf motif at the top-right end
    final leafPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // A beautiful leaf shape
    final leafPath = Path()
      ..moveTo(width * 0.6, height * 0.2)
      ..quadraticBezierTo(width * 0.7, height * 0.05, width * 0.8, height * 0.1)
      ..quadraticBezierTo(width * 0.75, height * 0.25, width * 0.6, height * 0.2);

    canvas.drawPath(leafPath, leafPaint);

    // Add a small decorative dot to anchor the route origin
    final dotPaint = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(width * 0.2, height * 0.8), 4.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant LogoPainter oldDelegate) => oldDelegate.color != color;
}
