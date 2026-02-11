import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../platform/ar_bridge.dart';
import '../theme/app_theme.dart';

/// CustomPainter for rendering AR boundary ribbons, ghost line, and polygon fill
/// This is the "ink" layer that visualizes measurements in real-time
class BoundaryRibbonPainter extends CustomPainter {
  final List<ProjectedPoint> projectedPoints;
  final Offset? ghostLineEnd; // Camera center for "next point preview"
  final bool shouldClose; // Close polygon when 3+ points
  final bool isTrackingStable;

  const BoundaryRibbonPainter({
    required this.projectedPoints,
    this.ghostLineEnd,
    this.shouldClose = false,
    this.isTrackingStable = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (projectedPoints.isEmpty) return;

    // Filter visible points only
    final visiblePoints = projectedPoints.where((p) => p.visible).toList();
    if (visiblePoints.isEmpty) return;

    // Draw polygon fill (if closed and 3+ points)
    if (shouldClose && visiblePoints.length >= 3) {
      _drawPolygonFill(canvas, visiblePoints);
    }

    // Draw ribbons connecting points
    if (visiblePoints.length >= 2) {
      _drawRibbons(canvas, visiblePoints);
    }

    // Draw ghost line (preview of next segment)
    if (visiblePoints.isNotEmpty && ghostLineEnd != null) {
      _drawGhostLine(canvas, visiblePoints.last, ghostLineEnd!);
    }

    // Draw point markers
    for (final point in visiblePoints) {
      _drawPointMarker(canvas, point);
    }
  }

  /// Draw translucent green fill inside polygon
  void _drawPolygonFill(Canvas canvas, List<ProjectedPoint> points) {
    final fillPaint = Paint()
      ..color = AppTheme.successGreen.withOpacity(0.15)
      ..style = PaintingStyle.fill;

    final path = Path();
    path.moveTo(points[0].screenX, points[0].screenY);

    for (int i = 1; i < points.length; i++) {
      path.lineTo(points[i].screenX, points[i].screenY);
    }

    // Close to first point
    path.lineTo(points[0].screenX, points[0].screenY);
    path.close();

    canvas.drawPath(path, fillPaint);
  }

  /// Draw ribbons connecting boundary points
  /// Ribbon thickness scales with distance (depth illusion)
  void _drawRibbons(Canvas canvas, List<ProjectedPoint> points) {
    for (int i = 0; i < points.length - 1; i++) {
      final start = points[i];
      final end = points[i + 1];

      // Depth-based thickness: closer = thicker
      final avgDistance = (start.distance + end.distance) / 2;
      final thickness = _calculateRibbonThickness(avgDistance);

      final ribbonPaint = Paint()
        ..color = AppTheme.primaryGreen.withOpacity(0.9)
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      // Draw ribbon segment
      canvas.drawLine(
        Offset(start.screenX, start.screenY),
        Offset(end.screenX, end.screenY),
        ribbonPaint,
      );

      // Draw subtle glow effect
      final glowPaint = Paint()
        ..color = AppTheme.accentGreen.withOpacity(0.3)
        ..strokeWidth = thickness + 4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      canvas.drawLine(
        Offset(start.screenX, start.screenY),
        Offset(end.screenX, end.screenY),
        glowPaint,
      );
    }

    // Draw closing ribbon (last point → first point) if should close
    if (shouldClose && points.length >= 3) {
      final start = points.last;
      final end = points.first;

      final avgDistance = (start.distance + end.distance) / 2;
      final thickness = _calculateRibbonThickness(avgDistance);

      final closingPaint = Paint()
        ..color = AppTheme.successGreen.withOpacity(0.9)
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(start.screenX, start.screenY),
        Offset(end.screenX, end.screenY),
        closingPaint,
      );
    }
  }

  /// Draw "ghost line" from last point to camera center (next point preview)
  /// Changes color based on tracking stability
  void _drawGhostLine(Canvas canvas, ProjectedPoint lastPoint, Offset center) {
    final ghostColor = isTrackingStable
        ? AppTheme.accentGreen.withOpacity(0.5)
        : Colors.red.withOpacity(0.6);

    // Animated dashed line effect
    final dashPaint = Paint()
      ..color = ghostColor
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    _drawDashedLine(
      canvas,
      Offset(lastPoint.screenX, lastPoint.screenY),
      center,
      dashPaint,
      dashLength: 10,
      gapLength: 8,
    );

    // Subtle glow on ghost line
    final glowPaint = Paint()
      ..color = ghostColor.withOpacity(0.2)
      ..strokeWidth = 6.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawLine(
      Offset(lastPoint.screenX, lastPoint.screenY),
      center,
      glowPaint,
    );
  }

  /// Draw point marker (corner indicator)
  void _drawPointMarker(Canvas canvas, ProjectedPoint point) {
    final position = Offset(point.screenX, point.screenY);

    // Outer ring (white outline)
    final outerPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(position, 12, outerPaint);

    // Inner circle (green)
    final innerPaint = Paint()
      ..color = AppTheme.primaryGreen
      ..style = PaintingStyle.fill;

    canvas.drawCircle(position, 8, innerPaint);

    // Subtle shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

    canvas.drawCircle(position, 11, shadowPaint);
  }

  /// Calculate ribbon thickness based on distance from camera
  /// Closer points → thicker ribbons (depth illusion)
  double _calculateRibbonThickness(double distance) {
    const minThickness = 4.0;
    const maxThickness = 12.0;
    const referenceDistance = 5.0; // 5 meters is "normal" thickness

    // Logarithmic scaling for natural depth perception
    final scale = referenceDistance / math.max(distance, 1.0);
    final thickness = minThickness + (maxThickness - minThickness) * scale;

    return thickness.clamp(minThickness, maxThickness);
  }

  /// Draw dashed line (for ghost line effect)
  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dashLength = 5,
    double gapLength = 3,
  }) {
    final path = Path();
    final totalDistance = (end - start).distance;
    final dashCount = (totalDistance / (dashLength + gapLength)).floor();

    final direction = (end - start) / totalDistance;

    double currentDistance = 0;
    for (int i = 0; i < dashCount; i++) {
      final dashStart = start + direction * currentDistance;
      currentDistance += dashLength;
      final dashEnd =
          start + direction * math.min(currentDistance, totalDistance);

      path.moveTo(dashStart.dx, dashStart.dy);
      path.lineTo(dashEnd.dx, dashEnd.dy);

      currentDistance += gapLength;
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant BoundaryRibbonPainter oldDelegate) {
    return oldDelegate.projectedPoints != projectedPoints ||
        oldDelegate.ghostLineEnd != ghostLineEnd ||
        oldDelegate.shouldClose != shouldClose ||
        oldDelegate.isTrackingStable != isTrackingStable;
  }
}
