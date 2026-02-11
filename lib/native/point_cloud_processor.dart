import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'shamba_native.dart';

/// AR point cloud processing and 3D geometry
class PointCloudProcessor {
  /// Calculate slope from 3D point cloud
  ///
  /// Returns slope as percentage.
  /// Useful for terrain analysis and land suitability.
  static double calculateSlope(List<double> x, List<double> y, List<double> z) {
    if (x.length != y.length || y.length != z.length || x.length < 2) {
      return 0.0;
    }

    try {
      final xPtr = malloc<ffi.Float>(x.length);
      final yPtr = malloc<ffi.Float>(y.length);
      final zPtr = malloc<ffi.Float>(z.length);

      for (int i = 0; i < x.length; i++) {
        xPtr[i] = x[i];
        yPtr[i] = y[i];
        zPtr[i] = z[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Float Function(
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Int32,
            ),
            double Function(
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              int,
            )
          >('ffi_calculate_slope');

      final slope = fn(xPtr, yPtr, zPtr, x.length);

      malloc.free(xPtr);
      malloc.free(yPtr);
      malloc.free(zPtr);

      return slope;
    } catch (e) {
      debugPrint('Error calculating slope in native code: $e');
      return 0.0;
    }
  }

  /// Smooth boundary points using moving average
  ///
  /// Reduces noise in AR boundary tracking.
  /// Returns smoothed coordinates.
  static Map<String, List<double>>? smoothBoundary(
    List<double> x,
    List<double> y,
    List<double> z,
    int windowSize,
  ) {
    if (x.length != y.length || y.length != z.length || x.length < windowSize) {
      return null;
    }

    try {
      final xPtr = malloc<ffi.Float>(x.length);
      final yPtr = malloc<ffi.Float>(y.length);
      final zPtr = malloc<ffi.Float>(z.length);

      for (int i = 0; i < x.length; i++) {
        xPtr[i] = x[i];
        yPtr[i] = y[i];
        zPtr[i] = z[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Int32 Function(
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Int32,
              ffi.Int32,
            ),
            int Function(
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              int,
              int,
            )
          >('ffi_smooth_boundary');

      final result = fn(xPtr, yPtr, zPtr, x.length, windowSize);

      if (result > 0) {
        final smoothedX = <double>[];
        final smoothedY = <double>[];
        final smoothedZ = <double>[];

        for (int i = 0; i < x.length; i++) {
          smoothedX.add(xPtr[i]);
          smoothedY.add(yPtr[i]);
          smoothedZ.add(zPtr[i]);
        }

        malloc.free(xPtr);
        malloc.free(yPtr);
        malloc.free(zPtr);

        return {'x': smoothedX, 'y': smoothedY, 'z': smoothedZ};
      }

      malloc.free(xPtr);
      malloc.free(yPtr);
      malloc.free(zPtr);

      return null;
    } catch (e) {
      debugPrint('Error smoothing boundary in native code: $e');
      return null;
    }
  }

  /// Detect ground plane from AR point cloud
  ///
  /// Returns plane equation [a, b, c, d] where ax + by + cz + d = 0
  /// and number of inlier points.
  static Map<String, dynamic>? detectGroundPlane(
    List<double> x,
    List<double> y,
    List<double> z,
  ) {
    if (x.length != y.length || y.length != z.length || x.length < 3) {
      return null;
    }

    try {
      final xPtr = malloc<ffi.Float>(x.length);
      final yPtr = malloc<ffi.Float>(y.length);
      final zPtr = malloc<ffi.Float>(z.length);
      final planePtr = malloc<ffi.Float>(4);

      for (int i = 0; i < x.length; i++) {
        xPtr[i] = x[i];
        yPtr[i] = y[i];
        zPtr[i] = z[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Int32 Function(
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Int32,
              ffi.Pointer<ffi.Float>,
            ),
            int Function(
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Float>,
              int,
              ffi.Pointer<ffi.Float>,
            )
          >('ffi_detect_ground_plane');

      final inliers = fn(xPtr, yPtr, zPtr, x.length, planePtr);

      final planeEquation = [
        planePtr[0],
        planePtr[1],
        planePtr[2],
        planePtr[3],
      ];

      malloc.free(xPtr);
      malloc.free(yPtr);
      malloc.free(zPtr);
      malloc.free(planePtr);

      return {'plane_equation': planeEquation, 'inliers': inliers};
    } catch (e) {
      debugPrint('Error detecting ground plane in native code: $e');
      return null;
    }
  }
}
