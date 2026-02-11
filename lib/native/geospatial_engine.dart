import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'shamba_native.dart';

/// High-performance geospatial calculations using C++
class GeospatialEngine {
  /// Calculate polygon area in square meters
  ///
  /// Uses Haversine formula for accurate GPS-based area calculation.
  /// Much faster than Dart implementation for 50+ points.
  static double calculateArea(List<double> latitudes, List<double> longitudes) {
    if (latitudes.length != longitudes.length || latitudes.length < 3) {
      return 0.0;
    }

    try {
      final latPtr = malloc<ffi.Double>(latitudes.length);
      final lonPtr = malloc<ffi.Double>(longitudes.length);

      for (int i = 0; i < latitudes.length; i++) {
        latPtr[i] = latitudes[i];
        lonPtr[i] = longitudes[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Double Function(
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              ffi.Int32,
            ),
            double Function(
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              int,
            )
          >('ffi_calculate_area');

      final area = fn(latPtr, lonPtr, latitudes.length);

      malloc.free(latPtr);
      malloc.free(lonPtr);

      return area;
    } catch (e) {
      debugPrint('Error calculating area in native code: $e');
      return 0.0;
    }
  }

  /// Calculate polygon perimeter in meters
  static double calculatePerimeter(
    List<double> latitudes,
    List<double> longitudes,
  ) {
    if (latitudes.length != longitudes.length || latitudes.length < 2) {
      return 0.0;
    }

    try {
      final latPtr = malloc<ffi.Double>(latitudes.length);
      final lonPtr = malloc<ffi.Double>(longitudes.length);

      for (int i = 0; i < latitudes.length; i++) {
        latPtr[i] = latitudes[i];
        lonPtr[i] = longitudes[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Double Function(
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              ffi.Int32,
            ),
            double Function(
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              int,
            )
          >('ffi_calculate_perimeter');

      final perimeter = fn(latPtr, lonPtr, latitudes.length);

      malloc.free(latPtr);
      malloc.free(lonPtr);

      return perimeter;
    } catch (e) {
      debugPrint('Error calculating perimeter in native code: $e');
      return 0.0;
    }
  }

  /// Calculate distance between two GPS points using Haversine formula
  static double haversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    try {
      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Double Function(ffi.Double, ffi.Double, ffi.Double, ffi.Double),
            double Function(double, double, double, double)
          >('ffi_haversine_distance');

      return fn(lat1, lon1, lat2, lon2);
    } catch (e) {
      debugPrint('Error calculating distance in native code: $e');
      return 0.0;
    }
  }

  /// Convert square meters to acres
  static double metersToAcres(double squareMeters) {
    try {
      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Double Function(ffi.Double),
            double Function(double)
          >('ffi_meters_to_acres');

      return fn(squareMeters);
    } catch (e) {
      return squareMeters / 4046.86;
    }
  }

  /// Convert square meters to hectares
  static double metersToHectares(double squareMeters) {
    try {
      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Double Function(ffi.Double),
            double Function(double)
          >('ffi_meters_to_hectares');

      return fn(squareMeters);
    } catch (e) {
      return squareMeters / 10000.0;
    }
  }

  /// Calculate convex hull for boundary points
  ///
  /// Returns simplified boundary points (convex hull).
  /// Useful for detecting outliers and simplifying boundaries.
  static List<Map<String, double>>? calculateConvexHull(
    List<double> latitudes,
    List<double> longitudes,
  ) {
    if (latitudes.length != longitudes.length || latitudes.length < 3) {
      return null;
    }

    try {
      final inLatPtr = malloc<ffi.Double>(latitudes.length);
      final inLonPtr = malloc<ffi.Double>(longitudes.length);
      final outLatPtr = malloc<ffi.Double>(latitudes.length);
      final outLonPtr = malloc<ffi.Double>(latitudes.length);

      for (int i = 0; i < latitudes.length; i++) {
        inLatPtr[i] = latitudes[i];
        inLonPtr[i] = longitudes[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Int32 Function(
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              ffi.Int32,
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              ffi.Int32,
            ),
            int Function(
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              int,
              ffi.Pointer<ffi.Double>,
              ffi.Pointer<ffi.Double>,
              int,
            )
          >('ffi_calculate_convex_hull');

      final hullCount = fn(
        inLatPtr,
        inLonPtr,
        latitudes.length,
        outLatPtr,
        outLonPtr,
        latitudes.length,
      );

      final result = <Map<String, double>>[];
      for (int i = 0; i < hullCount; i++) {
        result.add({'latitude': outLatPtr[i], 'longitude': outLonPtr[i]});
      }

      malloc.free(inLatPtr);
      malloc.free(inLonPtr);
      malloc.free(outLatPtr);
      malloc.free(outLonPtr);

      return result;
    } catch (e) {
      debugPrint('Error calculating convex hull in native code: $e');
      return null;
    }
  }
}
