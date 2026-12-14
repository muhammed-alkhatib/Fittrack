import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';

enum FlatIconType { salad, protein, drink, workout, chest, arm, leg, medal }

class FlatVectorIcon extends StatelessWidget {
  const FlatVectorIcon({
    required this.type,
    this.size = 40,
    this.color,
    this.locked = false,
    super.key,
  });

  final FlatIconType type;
  final double size;
  final Color? color;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final icon = CustomPaint(
      size: Size.square(size),
      painter: _FlatVectorPainter(type: type, accent: color),
    );
    if (!locked) return icon;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix([
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0.2126,
        0.7152,
        0.0722,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
      ]),
      child: icon,
    );
  }
}

class _FlatVectorPainter extends CustomPainter {
  _FlatVectorPainter({required this.type, required this.accent});

  final FlatIconType type;
  final Color? accent;

  static const _outline = AppColors.primaryBackground;
  static const _green = Color(0xFF75C96B);
  static const _leaf = Color(0xFFB4E078);
  static const _protein = Color(0xFFD58A54);
  static const _gold = Color(0xFFFFC857);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);
    final stroke = Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..style = PaintingStyle.fill;
    switch (type) {
      case FlatIconType.salad:
        _paintSalad(canvas, fill, stroke);
        break;
      case FlatIconType.protein:
        _paintProtein(canvas, fill, stroke);
        break;
      case FlatIconType.drink:
        _paintDrink(canvas, fill, stroke);
        break;
      case FlatIconType.workout:
        _paintWorkout(canvas, fill, stroke);
        break;
      case FlatIconType.chest:
        _paintChest(canvas, fill, stroke);
        break;
      case FlatIconType.arm:
        _paintArm(canvas, fill, stroke);
        break;
      case FlatIconType.leg:
        _paintLeg(canvas, fill, stroke);
        break;
      case FlatIconType.medal:
        _paintMedal(canvas, fill, stroke);
        break;
    }
    canvas.restore();
  }

  void _paintSalad(Canvas canvas, Paint fill, Paint stroke) {
    final bowl = Path()
      ..moveTo(18, 53)
      ..quadraticBezierTo(50, 94, 82, 53)
      ..close();
    fill.color = const Color(0xFF74B9C2);
    canvas.drawPath(bowl, fill);
    canvas.drawPath(bowl, stroke);
    fill.color = _green;
    canvas.drawOval(const Rect.fromLTWH(27, 24, 28, 38), fill);
    canvas.drawOval(const Rect.fromLTWH(46, 18, 28, 42), fill);
    fill.color = _leaf;
    canvas.drawOval(const Rect.fromLTWH(38, 29, 22, 32), fill);
    fill.color = const Color(0xFFFF6B61);
    canvas.drawCircle(const Offset(35, 49), 7, fill);
    canvas.drawCircle(const Offset(65, 43), 6, fill);
    canvas.drawLine(const Offset(32, 35), const Offset(45, 54), stroke);
    canvas.drawLine(const Offset(60, 29), const Offset(53, 52), stroke);
    canvas.drawPath(bowl, stroke);
  }

  void _paintProtein(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = const Color(0xFFF4D38D);
    canvas.drawOval(const Rect.fromLTWH(10, 28, 80, 52), fill);
    canvas.drawOval(const Rect.fromLTWH(10, 28, 80, 52), stroke);
    fill.color = _protein;
    final fillet = Path()
      ..moveTo(26, 62)
      ..cubicTo(25, 45, 44, 34, 65, 40)
      ..cubicTo(80, 45, 75, 63, 61, 69)
      ..cubicTo(44, 77, 29, 73, 26, 62)
      ..close();
    canvas.drawPath(fillet, fill);
    canvas.drawPath(fillet, stroke);
    fill.color = const Color(0xFFF3B45C);
    canvas.drawCircle(const Offset(72, 39), 7, fill);
    canvas.drawLine(const Offset(40, 47), const Offset(60, 59), stroke);
  }

  void _paintDrink(Canvas canvas, Paint fill, Paint stroke) {
    final cup = Path()
      ..moveTo(24, 27)
      ..lineTo(76, 27)
      ..lineTo(69, 82)
      ..quadraticBezierTo(50, 92, 31, 82)
      ..close();
    fill.color = const Color(0xFF79C7D8);
    canvas.drawPath(cup, fill);
    canvas.drawPath(cup, stroke);
    fill.color = const Color(0xFFB7E778);
    canvas.drawOval(const Rect.fromLTWH(30, 48, 40, 13), fill);
    canvas.drawLine(const Offset(59, 27), const Offset(75, 9), stroke);
    canvas.drawLine(const Offset(24, 27), const Offset(76, 27), stroke);
    fill.color = const Color(0xFFFF6B61);
    canvas.drawCircle(const Offset(43, 45), 5, fill);
  }

  void _paintWorkout(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = accent ?? const Color(0xFFD8F946);
    final bar = RRect.fromRectAndRadius(
      const Rect.fromLTWH(18, 43, 64, 14),
      const Radius.circular(7),
    );
    canvas.drawRRect(bar, fill);
    canvas.drawRRect(bar, stroke);
    for (final x in [15.0, 27.0, 73.0, 85.0]) {
      final plate = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 5, 28, 10, 44),
        const Radius.circular(4),
      );
      fill.color = accent ?? const Color(0xFFD8F946);
      canvas.drawRRect(plate, fill);
      canvas.drawRRect(plate, stroke);
    }
  }

  void _paintChest(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = accent ?? const Color(0xFFFF3B4E);
    final left = Path()
      ..moveTo(48, 36)
      ..cubicTo(36, 25, 16, 29, 17, 47)
      ..cubicTo(18, 60, 33, 68, 48, 63)
      ..close();
    final right = Path()
      ..moveTo(52, 36)
      ..cubicTo(64, 25, 84, 29, 83, 47)
      ..cubicTo(82, 60, 67, 68, 52, 63)
      ..close();
    for (final side in [left, right]) {
      canvas.drawPath(side, fill);
      canvas.drawPath(side, stroke);
    }
    canvas.drawLine(const Offset(50, 34), const Offset(50, 66), stroke);
    fill.color = _gold;
    canvas.drawCircle(const Offset(28, 43), 4, fill);
    canvas.drawCircle(const Offset(72, 43), 4, fill);
  }

  void _paintArm(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = accent ?? const Color(0xFFFF3B4E);
    final arm = Path()
      ..moveTo(20, 66)
      ..cubicTo(31, 57, 34, 41, 47, 34)
      ..cubicTo(57, 28, 69, 33, 70, 44)
      ..cubicTo(79, 45, 86, 54, 82, 63)
      ..lineTo(67, 73)
      ..cubicTo(57, 78, 51, 70, 56, 61)
      ..cubicTo(48, 57, 43, 67, 37, 73)
      ..close();
    canvas.drawPath(arm, fill);
    canvas.drawPath(arm, stroke);
    canvas.drawLine(const Offset(42, 48), const Offset(61, 58), stroke);
    fill.color = _gold;
    canvas.drawCircle(const Offset(51, 42), 4, fill);
  }

  void _paintLeg(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = accent ?? const Color(0xFFFF3B4E);
    final leftLeg = Path()
      ..moveTo(27, 24)
      ..cubicTo(18, 34, 27, 51, 32, 61)
      ..lineTo(35, 83)
      ..quadraticBezierTo(43, 90, 48, 82)
      ..lineTo(49, 53)
      ..cubicTo(46, 39, 43, 28, 40, 23)
      ..close();
    final rightLeg = Path()
      ..moveTo(73, 24)
      ..cubicTo(82, 34, 73, 51, 68, 61)
      ..lineTo(65, 83)
      ..quadraticBezierTo(57, 90, 52, 82)
      ..lineTo(51, 53)
      ..cubicTo(54, 39, 57, 28, 60, 23)
      ..close();
    for (final side in [leftLeg, rightLeg]) {
      canvas.drawPath(side, fill);
      canvas.drawPath(side, stroke);
    }
    canvas.drawLine(const Offset(35, 45), const Offset(42, 62), stroke);
    canvas.drawLine(const Offset(65, 45), const Offset(58, 62), stroke);
  }

  void _paintMedal(Canvas canvas, Paint fill, Paint stroke) {
    fill.color = const Color(0xFF8BB9E8);
    final ribbons = Path()
      ..moveTo(34, 58)
      ..lineTo(28, 92)
      ..lineTo(49, 80)
      ..lineTo(53, 60)
      ..close();
    canvas.drawPath(ribbons, fill);
    canvas.drawPath(ribbons, stroke);
    final secondRibbon = Path()
      ..moveTo(51, 60)
      ..lineTo(54, 81)
      ..lineTo(76, 92)
      ..lineTo(68, 57)
      ..close();
    canvas.drawPath(secondRibbon, fill);
    canvas.drawPath(secondRibbon, stroke);
    fill.color = accent ?? _gold;
    canvas.drawCircle(const Offset(50, 42), 28, fill);
    canvas.drawCircle(const Offset(50, 42), 28, stroke);
    final star = Path();
    for (var point = 0; point < 10; point++) {
      final angle = -1.5708 + point * 0.6283;
      final radius = point.isEven ? 17.0 : 8.0;
      final offset = Offset(
        50 + radius * math.cos(angle),
        42 + radius * math.sin(angle),
      );
      if (point == 0) {
        star.moveTo(offset.dx, offset.dy);
      } else {
        star.lineTo(offset.dx, offset.dy);
      }
    }
    star.close();
    fill.color = const Color(0xFFFFF1BF);
    canvas.drawPath(star, fill);
    canvas.drawPath(star, stroke);
  }

  @override
  bool shouldRepaint(covariant _FlatVectorPainter oldDelegate) =>
      oldDelegate.type != type || oldDelegate.accent != accent;
}
