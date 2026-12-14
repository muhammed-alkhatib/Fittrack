import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';

/// Anatomical Front/Back muscle diagram painter using smooth cubic Bezier curves
/// (`Path.cubicTo`) and normalized coordinate hit-testing (`muscleAt`).
///
/// Educational note:
/// Normalized coordinates `(0..1, 0..1)` inside a centered bounding box allow the
/// same silhouette geometry and `Path.contains(local)` hit-testing to scale
/// cleanly across narrow mobile devices and wide desktop/Chrome windows.
class MuscleHeatmapPainter extends CustomPainter {
  const MuscleHeatmapPainter({
    required this.selectedMuscle,
    required this.isBackView,
    this.activeWorkoutMuscles = const {},
    this.completedMuscles = const {},
    this.primaryColor = AppColors.accentRed,
    this.completedColor = AppColors.accentLime,
    this.surfaceColor = AppColors.surfaceElevated,
    this.outlineColor = AppColors.primaryBackground,
  });

  final String selectedMuscle;
  final bool isBackView;
  final Set<String> activeWorkoutMuscles;
  final Set<String> completedMuscles;
  final Color primaryColor;
  final Color completedColor;
  final Color surfaceColor;
  final Color outlineColor;

  static const double figureHeightFactor = 0.91;
  static const double figureTopFactor = 0.045;

  static final Float64List _mirrorMatrix = Float64List.fromList([
    -1, 0, 0, 0, //
    0, 1, 0, 0, //
    0, 0, 1, 0, //
    1, 0, 0, 1, //
  ]);

  static double figureWidth(Size size) =>
      math.min(size.width * 0.5, size.height * figureHeightFactor * 0.62);

  /// Maps a tap offset on the canvas to the canonical anatomical muscle key.
  String? muscleAt(Offset position, Size size) {
    if (position.dx < 0 ||
        position.dx > size.width ||
        position.dy < 0 ||
        position.dy > size.height) {
      return null;
    }

    final figHeight = size.height * figureHeightFactor;
    final figWidth = figureWidth(size);
    final centerX = size.width / 2;
    final local = Offset(
      (position.dx - centerX + figWidth / 2) / figWidth,
      (position.dy - size.height * figureTopFactor) / figHeight,
    );

    if (local.dx < 0 || local.dx > 1 || local.dy < 0 || local.dy > 1) {
      return null;
    }

    final regions = _musclePaths(isBackView);
    for (final region in regions.entries.toList().reversed) {
      if (region.value.any((path) => path.contains(local))) {
        return region.key;
      }
    }
    return null;
  }

  bool _isPrimary(String muscle) => selectedMuscle == muscle;

  bool _isCompleted(String muscle) => completedMuscles.contains(muscle);

  bool _isSupporting(String muscle) {
    if (activeWorkoutMuscles.contains(muscle)) return true;

    const supportMap = <String, Set<String>>{
      'Chest': {'Front Delts', 'Triceps'},
      'Front Delts': {'Chest', 'Triceps'},
      'Biceps': {'Forearms'},
      'Forearms': {'Biceps'},
      'Abs': {'Obliques'},
      'Obliques': {'Abs'},
      'Quads': {'Abs', 'Calves'},
      'Traps': {'Rear Delts', 'Lats'},
      'Rear Delts': {'Traps', 'Lats'},
      'Lats': {'Lower Back', 'Traps'},
      'Lower Back': {'Lats', 'Glutes'},
      'Triceps': {'Rear Delts'},
      'Glutes': {'Hamstrings', 'Lower Back'},
      'Hamstrings': {'Glutes', 'Calves'},
      'Calves': {'Hamstrings'},
      'Upper Body': {
        'Chest',
        'Front Delts',
        'Biceps',
        'Forearms',
        'Abs',
        'Obliques',
        'Traps',
        'Rear Delts',
        'Lats',
        'Lower Back',
        'Triceps',
      },
      'Push': {'Chest', 'Front Delts', 'Triceps'},
      'Pull': {'Lats', 'Traps', 'Rear Delts', 'Biceps'},
      'Legs': {'Quads', 'Hamstrings', 'Glutes', 'Calves'},
      'Leg Day': {'Quads', 'Hamstrings', 'Glutes', 'Calves'},
      'Chest Day': {'Chest', 'Front Delts', 'Triceps'},
    };
    return supportMap[selectedMuscle]?.contains(muscle) ?? false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final figHeight = size.height * figureHeightFactor;
    final figWidth = figureWidth(size);
    final top = size.height * figureTopFactor;

    canvas.save();
    canvas.translate(size.width / 2 - figWidth / 2, top);
    canvas.scale(figWidth, figHeight);
    _paintFigure(canvas, isBackView);
    canvas.restore();
  }

  void _paintFigure(Canvas canvas, bool isBack) {
    final baseFill = Paint()
      ..color = surfaceColor
      ..style = PaintingStyle.fill;

    final bodyRimHighlight = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.011
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final silhouetteOutline = Paint()
      ..color = outlineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.008
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Draw unified body silhouette: limbs & head behind torso for clean layering.
    final basePaths = [
      _head(),
      _bodySilhouette(),
    ];

    for (final path in basePaths) {
      canvas.drawPath(path, baseFill);
      canvas.drawPath(path, bodyRimHighlight);
      canvas.drawPath(path, silhouetteOutline);
    }

    final muscleOutline = Paint()
      ..color = outlineColor.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.0055
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    for (final entry in _musclePaths(isBack).entries) {
      final isDone = _isCompleted(entry.key);
      final isPrimary = _isPrimary(entry.key);
      final isSupport = _isSupporting(entry.key);

      final Color color;
      if (isDone) {
        color = completedColor;
      } else if (isPrimary) {
        color = primaryColor;
      } else if (isSupport) {
        color = primaryColor.withValues(alpha: 0.45);
      } else {
        color = outlineColor.withValues(alpha: 0.42);
      }

      final muscleFill = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      final activeGlow = (isPrimary || isDone)
          ? (Paint()
              ..color = color.withValues(alpha: 0.28)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.014
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.018))
          : null;

      for (final path in entry.value) {
        if (activeGlow != null) {
          canvas.drawPath(path, activeGlow);
        }
        canvas.drawPath(path, muscleFill);
        canvas.drawPath(path, muscleOutline);
      }
    }

    _paintAnatomicalDetails(canvas, isBack);
  }

  void _paintAnatomicalDetails(Canvas canvas, bool isBack) {
    final detailStroke = Paint()
      ..color = outlineColor.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.0042
      ..strokeCap = StrokeCap.round;

    final centerLine = Path()
      ..moveTo(0.50, isBack ? 0.175 : 0.215)
      ..lineTo(0.50, isBack ? 0.515 : 0.515);
    canvas.drawPath(centerLine, detailStroke);

    if (!isBack) {
      // Subtle collarbone & knee lines for realistic anatomical depth.
      final collarLeft = Path()
        ..moveTo(0.475, 0.195)
        ..quadraticBezierTo(0.40, 0.205, 0.32, 0.192);
      canvas.drawPath(collarLeft, detailStroke);
      canvas.drawPath(_mirror(collarLeft), detailStroke);

      final kneeLeft = Path()
        ..moveTo(0.395, 0.742)
        ..quadraticBezierTo(0.425, 0.758, 0.452, 0.742);
      canvas.drawPath(kneeLeft, detailStroke);
      canvas.drawPath(_mirror(kneeLeft), detailStroke);
    } else {
      final kneeFoldLeft = Path()
        ..moveTo(0.39, 0.752)
        ..quadraticBezierTo(0.422, 0.744, 0.452, 0.752);
      canvas.drawPath(kneeFoldLeft, detailStroke);
      canvas.drawPath(_mirror(kneeFoldLeft), detailStroke);
    }
  }

  Map<String, List<Path>> _musclePaths(bool isBack) {
    if (!isBack) {
      return {
        'Chest': _both(_chestLeft()),
        'Front Delts': _both(_frontDeltLeft()),
        'Biceps': _both(_bicepLeft()),
        'Forearms': _both(_forearmLeft()),
        'Abs': _abs(),
        'Obliques': _both(_obliqueLeft()),
        'Quads': _both(_quadLeft()),
      };
    }

    return {
      'Traps': [_traps()],
      'Rear Delts': _both(_rearDeltLeft()),
      'Lats': _both(_latLeft()),
      'Lower Back': [_lowerBack()],
      'Triceps': _both(_tricepLeft()),
      'Glutes': _both(_gluteLeft()),
      'Hamstrings': _both(_hamstringLeft()),
      'Calves': _both(_calfMuscleLeft()),
    };
  }

  Path _mirror(Path leftPath) => leftPath.transform(_mirrorMatrix);

  List<Path> _both(Path leftPath) => [leftPath, _mirror(leftPath)];

  /// Sculpted head with natural cranium, temple, cheekbone, and chin contour.
  Path _head() => Path()
    ..moveTo(0.50, 0.015)
    ..cubicTo(0.555, 0.015, 0.574, 0.048, 0.568, 0.085)
    ..cubicTo(0.564, 0.112, 0.538, 0.138, 0.50, 0.140)
    ..cubicTo(0.462, 0.138, 0.436, 0.112, 0.432, 0.085)
    ..cubicTo(0.426, 0.048, 0.445, 0.015, 0.50, 0.015)
    ..close();

  /// Continuous anatomical silhouette with realistic athletic proportions:
  /// neck -> trapezius -> deltoids -> separated angled arms & hands ->
  /// V-taper torso -> hips -> separated thighs, knees, calves & feet.
  Path _bodySilhouette() => Path()
    // Top of neck (left side)
    ..moveTo(0.456, 0.128)
    // Neck & trapezius slope into left deltoid
    ..cubicTo(0.454, 0.158, 0.435, 0.172, 0.365, 0.184)
    ..cubicTo(0.285, 0.194, 0.222, 0.214, 0.205, 0.268)
    // Outer upper arm -> elbow -> outer forearm -> wrist -> hand
    ..cubicTo(0.188, 0.312, 0.176, 0.358, 0.178, 0.398)
    ..cubicTo(0.160, 0.438, 0.146, 0.482, 0.142, 0.520)
    ..cubicTo(0.124, 0.542, 0.122, 0.576, 0.142, 0.586)
    ..cubicTo(0.158, 0.592, 0.174, 0.578, 0.182, 0.556)
    ..cubicTo(0.192, 0.558, 0.198, 0.542, 0.192, 0.522)
    // Inner forearm -> elbow crease -> inner bicep -> armpit (clean gap!)
    ..cubicTo(0.214, 0.486, 0.232, 0.442, 0.242, 0.402)
    ..cubicTo(0.264, 0.362, 0.282, 0.315, 0.288, 0.282)
    // Left lat / ribcage -> waist -> hip
    ..cubicTo(0.302, 0.338, 0.326, 0.392, 0.348, 0.440)
    ..cubicTo(0.354, 0.468, 0.342, 0.496, 0.338, 0.532)
    // Left outer thigh (quad sweep) -> knee -> outer calf -> ankle -> foot
    ..cubicTo(0.330, 0.588, 0.334, 0.652, 0.356, 0.714)
    ..cubicTo(0.366, 0.738, 0.372, 0.758, 0.368, 0.782)
    ..cubicTo(0.354, 0.818, 0.356, 0.862, 0.378, 0.905)
    ..cubicTo(0.390, 0.928, 0.394, 0.946, 0.392, 0.962)
    ..cubicTo(0.372, 0.974, 0.368, 0.988, 0.398, 0.990)
    ..cubicTo(0.432, 0.992, 0.452, 0.982, 0.446, 0.958)
    // Left inner ankle -> inner calf -> inner knee -> inner thigh -> groin
    ..cubicTo(0.444, 0.928, 0.458, 0.882, 0.464, 0.832)
    ..cubicTo(0.464, 0.796, 0.454, 0.768, 0.454, 0.742)
    ..cubicTo(0.466, 0.692, 0.482, 0.628, 0.494, 0.558)
    ..quadraticBezierTo(0.50, 0.548, 0.506, 0.558)
    // Right inner thigh -> inner knee -> inner calf -> inner ankle -> foot
    ..cubicTo(0.518, 0.628, 0.534, 0.692, 0.546, 0.742)
    ..cubicTo(0.546, 0.768, 0.536, 0.796, 0.536, 0.832)
    ..cubicTo(0.542, 0.882, 0.556, 0.928, 0.554, 0.958)
    ..cubicTo(0.548, 0.982, 0.568, 0.992, 0.602, 0.990)
    ..cubicTo(0.632, 0.988, 0.628, 0.974, 0.608, 0.962)
    ..cubicTo(0.606, 0.946, 0.610, 0.928, 0.622, 0.905)
    // Right outer calf -> knee -> outer thigh -> hip
    ..cubicTo(0.644, 0.862, 0.646, 0.818, 0.632, 0.782)
    ..cubicTo(0.628, 0.758, 0.634, 0.738, 0.644, 0.714)
    ..cubicTo(0.666, 0.652, 0.670, 0.588, 0.662, 0.532)
    // Right waist -> lat -> armpit -> inner bicep -> inner forearm -> hand
    ..cubicTo(0.658, 0.496, 0.646, 0.468, 0.652, 0.440)
    ..cubicTo(0.674, 0.392, 0.698, 0.338, 0.712, 0.282)
    ..cubicTo(0.718, 0.315, 0.736, 0.362, 0.758, 0.402)
    ..cubicTo(0.768, 0.442, 0.786, 0.486, 0.808, 0.522)
    ..cubicTo(0.802, 0.542, 0.808, 0.558, 0.818, 0.556)
    ..cubicTo(0.826, 0.578, 0.842, 0.592, 0.858, 0.586)
    ..cubicTo(0.878, 0.576, 0.876, 0.542, 0.858, 0.520)
    // Right outer forearm -> outer upper arm -> deltoid -> neck
    ..cubicTo(0.854, 0.482, 0.840, 0.438, 0.822, 0.398)
    ..cubicTo(0.824, 0.358, 0.812, 0.312, 0.795, 0.268)
    ..cubicTo(0.778, 0.214, 0.715, 0.194, 0.635, 0.184)
    ..cubicTo(0.565, 0.172, 0.546, 0.158, 0.544, 0.128)
    ..quadraticBezierTo(0.50, 0.154, 0.456, 0.128)
    ..close();

  Path _chestLeft() => Path()
    ..moveTo(0.492, 0.228)
    ..cubicTo(0.425, 0.218, 0.345, 0.222, 0.300, 0.248)
    ..cubicTo(0.285, 0.285, 0.305, 0.335, 0.375, 0.348)
    ..cubicTo(0.432, 0.356, 0.478, 0.345, 0.492, 0.326)
    ..close();

  Path _frontDeltLeft() => Path()
    ..moveTo(0.322, 0.198)
    ..cubicTo(0.262, 0.200, 0.218, 0.226, 0.208, 0.272)
    ..cubicTo(0.214, 0.300, 0.248, 0.308, 0.278, 0.288)
    ..cubicTo(0.296, 0.265, 0.308, 0.232, 0.322, 0.198)
    ..close();

  Path _rearDeltLeft() => Path()
    ..moveTo(0.325, 0.198)
    ..cubicTo(0.264, 0.200, 0.220, 0.228, 0.208, 0.276)
    ..cubicTo(0.216, 0.302, 0.252, 0.305, 0.282, 0.282)
    ..cubicTo(0.302, 0.260, 0.315, 0.230, 0.325, 0.198)
    ..close();

  Path _bicepLeft() => Path()
    ..moveTo(0.214, 0.298)
    ..cubicTo(0.186, 0.318, 0.182, 0.365, 0.198, 0.395)
    ..cubicTo(0.216, 0.405, 0.240, 0.394, 0.252, 0.365)
    ..cubicTo(0.266, 0.335, 0.262, 0.302, 0.242, 0.292)
    ..close();

  Path _tricepLeft() => Path()
    ..moveTo(0.214, 0.296)
    ..cubicTo(0.185, 0.318, 0.182, 0.368, 0.196, 0.400)
    ..cubicTo(0.218, 0.408, 0.242, 0.396, 0.254, 0.365)
    ..cubicTo(0.268, 0.334, 0.262, 0.298, 0.242, 0.290)
    ..close();

  Path _forearmLeft() => Path()
    ..moveTo(0.194, 0.406)
    ..cubicTo(0.172, 0.428, 0.156, 0.474, 0.152, 0.514)
    ..cubicTo(0.162, 0.522, 0.180, 0.520, 0.188, 0.510)
    ..cubicTo(0.208, 0.476, 0.224, 0.436, 0.230, 0.408)
    ..close();

  /// Anatomically sculpted 6-pack blocks with slight downward waist taper.
  List<Path> _abs() {
    final blocks = <Path>[];
    const rowTops = [0.352, 0.404, 0.456];
    const rowBottoms = [0.395, 0.447, 0.504];
    const outerLefts = [0.418, 0.422, 0.430];

    for (var row = 0; row < 3; row++) {
      final top = rowTops[row];
      final bottom = rowBottoms[row];
      final left = outerLefts[row];
      final right = 0.491;
      final midY = (top + bottom) / 2;

      final leftBlock = Path()
        ..moveTo(left + 0.008, top)
        ..quadraticBezierTo((left + right) / 2, top - 0.004, right, top + 0.004)
        ..lineTo(right, bottom - 0.004)
        ..quadraticBezierTo(
          (left + right) / 2,
          bottom + 0.004,
          left + (row == 2 ? 0.014 : 0.006),
          bottom,
        )
        ..quadraticBezierTo(left - 0.004, midY, left + 0.008, top)
        ..close();

      blocks.add(leftBlock);
      blocks.add(_mirror(leftBlock));
    }
    return blocks;
  }

  Path _obliqueLeft() => Path()
    ..moveTo(0.340, 0.365)
    ..cubicTo(0.362, 0.368, 0.392, 0.382, 0.410, 0.402)
    ..cubicTo(0.416, 0.440, 0.418, 0.478, 0.422, 0.508)
    ..cubicTo(0.392, 0.512, 0.362, 0.494, 0.354, 0.454)
    ..cubicTo(0.348, 0.420, 0.338, 0.390, 0.340, 0.365)
    ..close();

  Path _quadLeft() => Path()
    ..moveTo(0.354, 0.532)
    ..cubicTo(0.405, 0.538, 0.456, 0.552, 0.486, 0.576)
    ..cubicTo(0.478, 0.642, 0.464, 0.700, 0.448, 0.734)
    ..cubicTo(0.426, 0.742, 0.398, 0.736, 0.376, 0.716)
    ..cubicTo(0.352, 0.660, 0.342, 0.594, 0.354, 0.532)
    ..close();

  Path _traps() => Path()
    ..moveTo(0.456, 0.145)
    ..quadraticBezierTo(0.50, 0.168, 0.544, 0.145)
    ..cubicTo(0.562, 0.175, 0.618, 0.192, 0.672, 0.212)
    ..cubicTo(0.625, 0.265, 0.558, 0.328, 0.50, 0.378)
    ..cubicTo(0.442, 0.328, 0.375, 0.265, 0.328, 0.212)
    ..cubicTo(0.382, 0.192, 0.438, 0.175, 0.456, 0.145)
    ..close();

  Path _latLeft() => Path()
    ..moveTo(0.322, 0.245)
    ..cubicTo(0.368, 0.258, 0.426, 0.305, 0.485, 0.376)
    ..lineTo(0.485, 0.425)
    ..cubicTo(0.442, 0.442, 0.392, 0.445, 0.360, 0.435)
    ..cubicTo(0.330, 0.378, 0.302, 0.308, 0.322, 0.245)
    ..close();

  Path _lowerBack() => Path()
    ..moveTo(0.415, 0.420)
    ..quadraticBezierTo(0.50, 0.435, 0.585, 0.420)
    ..cubicTo(0.602, 0.452, 0.598, 0.482, 0.578, 0.502)
    ..quadraticBezierTo(0.50, 0.518, 0.422, 0.502)
    ..cubicTo(0.402, 0.482, 0.398, 0.452, 0.415, 0.420)
    ..close();

  Path _gluteLeft() => Path()
    ..moveTo(0.354, 0.502)
    ..cubicTo(0.402, 0.496, 0.454, 0.506, 0.492, 0.526)
    ..lineTo(0.488, 0.572)
    ..cubicTo(0.446, 0.592, 0.384, 0.590, 0.350, 0.560)
    ..cubicTo(0.342, 0.540, 0.344, 0.518, 0.354, 0.502)
    ..close();

  Path _hamstringLeft() => Path()
    ..moveTo(0.354, 0.578)
    ..cubicTo(0.392, 0.596, 0.446, 0.596, 0.484, 0.580)
    ..cubicTo(0.476, 0.646, 0.464, 0.702, 0.448, 0.740)
    ..cubicTo(0.422, 0.748, 0.392, 0.744, 0.374, 0.722)
    ..cubicTo(0.352, 0.672, 0.346, 0.620, 0.354, 0.578)
    ..close();

  Path _calfMuscleLeft() => Path()
    ..moveTo(0.376, 0.785)
    ..cubicTo(0.402, 0.774, 0.436, 0.776, 0.456, 0.795)
    ..cubicTo(0.466, 0.830, 0.460, 0.872, 0.442, 0.902)
    ..cubicTo(0.426, 0.916, 0.406, 0.914, 0.392, 0.896)
    ..cubicTo(0.366, 0.858, 0.360, 0.818, 0.376, 0.785)
    ..close();

  @override
  bool shouldRepaint(covariant MuscleHeatmapPainter oldDelegate) =>
      oldDelegate.selectedMuscle != selectedMuscle ||
      oldDelegate.isBackView != isBackView ||
      !_setsEqual(oldDelegate.activeWorkoutMuscles, activeWorkoutMuscles) ||
      !_setsEqual(oldDelegate.completedMuscles, completedMuscles);

  static bool _setsEqual(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}
