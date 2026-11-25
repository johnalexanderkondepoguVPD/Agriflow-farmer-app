import 'package:flutter/material.dart';

/// Reusable vector-drawn Warehouse icon matching Sri Siva Sai Seeds design system.
/// Replaces generic emojis/shop icons with a clean, realistic farmer godown visual.
class WarehouseIcon extends StatelessWidget {
  final double size;
  final Color color;
  final Color bgColor;
  final double borderRadius;

  const WarehouseIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF1B4D3E),
    this.bgColor = const Color(0xFFE7F4EB),
    this.borderRadius = 14,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 20,
      height: size + 20,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size(size, size),
        painter: _WarehousePainter(color: color),
      ),
    );
  }
}

class _WarehousePainter extends CustomPainter {
  final Color color;
  const _WarehousePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fillPaint = Paint()
      ..color = color.withOpacity(0.12)
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Roof peak points: top peak, right eave, left eave
    final roofPath = Path()
      ..moveTo(w * 0.5, h * 0.1)
      ..lineTo(w * 0.95, h * 0.38)
      ..lineTo(w * 0.05, h * 0.38)
      ..close();

    canvas.drawPath(roofPath, fillPaint);
    canvas.drawPath(roofPath, strokePaint);

    // Main Godown Building Body
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(w * 0.12, h * 0.38, w * 0.88, h * 0.9),
      const Radius.circular(2),
    );
    canvas.drawRRect(bodyRect, strokePaint);

    // Double Storage Shutter Doors
    final doorPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    // Left shutter door
    canvas.drawRect(
      Rect.fromLTRB(w * 0.28, h * 0.55, w * 0.48, h * 0.9),
      doorPaint,
    );
    // Right shutter door
    canvas.drawRect(
      Rect.fromLTRB(w * 0.52, h * 0.55, w * 0.72, h * 0.9),
      doorPaint,
    );

    // Shutter door horizontal slats
    canvas.drawLine(Offset(w * 0.28, h * 0.67), Offset(w * 0.48, h * 0.67), doorPaint);
    canvas.drawLine(Offset(w * 0.28, h * 0.79), Offset(w * 0.48, h * 0.79), doorPaint);
    canvas.drawLine(Offset(w * 0.52, h * 0.67), Offset(w * 0.72, h * 0.67), doorPaint);
    canvas.drawLine(Offset(w * 0.52, h * 0.79), Offset(w * 0.72, h * 0.79), doorPaint);
  }

  @override
  bool shouldRepaint(covariant _WarehousePainter oldDelegate) => oldDelegate.color != color;
}
