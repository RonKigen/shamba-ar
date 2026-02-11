import 'dart:ffi' as ffi;
import 'dart:typed_data';
import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'shamba_native.dart';

/// Image analysis using OpenCV
class ImageAnalyzer {
  /// Detect land boundaries from image
  ///
  /// Returns normalized boundary points (0-1 range).
  /// Useful for automatic boundary detection from aerial/ground photos.
  static List<Map<String, double>>? detectBoundaries(
    Uint8List imageData,
    int width,
    int height,
  ) {
    if (imageData.length != width * height * 3) {
      debugPrint('Invalid image data size');
      return null;
    }

    try {
      final imagePtr = malloc<ffi.Uint8>(imageData.length);
      final boundaryPtr = malloc<ffi.Float>(200); // Max 100 points
      final countPtr = malloc<ffi.Int32>();
      countPtr.value = 100; // Max points

      for (int i = 0; i < imageData.length; i++) {
        imagePtr[i] = imageData[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Int32 Function(
              ffi.Pointer<ffi.Uint8>,
              ffi.Int32,
              ffi.Int32,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Int32>,
            ),
            int Function(
              ffi.Pointer<ffi.Uint8>,
              int,
              int,
              ffi.Pointer<ffi.Float>,
              ffi.Pointer<ffi.Int32>,
            )
          >('ffi_detect_boundaries');

      final result = fn(imagePtr, width, height, boundaryPtr, countPtr);

      if (result > 0 && countPtr.value > 0) {
        final points = <Map<String, double>>[];
        for (int i = 0; i < countPtr.value; i++) {
          points.add({'x': boundaryPtr[i * 2], 'y': boundaryPtr[i * 2 + 1]});
        }

        malloc.free(imagePtr);
        malloc.free(boundaryPtr);
        malloc.free(countPtr);

        return points;
      }

      malloc.free(imagePtr);
      malloc.free(boundaryPtr);
      malloc.free(countPtr);

      return null;
    } catch (e) {
      debugPrint('Error detecting boundaries in native code: $e');
      return null;
    }
  }

  /// Analyze land features (vegetation, water, soil percentages)
  static Map<String, double>? analyzeLandFeatures(
    Uint8List imageData,
    int width,
    int height,
  ) {
    if (imageData.length != width * height * 3) {
      debugPrint('Invalid image data size');
      return null;
    }

    try {
      final imagePtr = malloc<ffi.Uint8>(imageData.length);
      final jsonPtr = malloc<ffi.Uint8>(256);

      for (int i = 0; i < imageData.length; i++) {
        imagePtr[i] = imageData[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Int32 Function(
              ffi.Pointer<ffi.Uint8>,
              ffi.Int32,
              ffi.Int32,
              ffi.Pointer<ffi.Uint8>,
              ffi.Int32,
            ),
            int Function(
              ffi.Pointer<ffi.Uint8>,
              int,
              int,
              ffi.Pointer<ffi.Uint8>,
              int,
            )
          >('ffi_analyze_land_features');

      final result = fn(imagePtr, width, height, jsonPtr, 256);

      if (result > 0) {
        // Parse JSON result
        final jsonString = String.fromCharCodes(
          jsonPtr.asTypedList(256).takeWhile((c) => c != 0),
        );

        malloc.free(imagePtr);
        malloc.free(jsonPtr);

        // Simple JSON parsing (expecting {"vegetation":XX,"water":YY,"soil":ZZ})
        final regex = RegExp(
          r'"vegetation":([\d.]+).*"water":([\d.]+).*"soil":([\d.]+)',
        );
        final match = regex.firstMatch(jsonString);

        if (match != null) {
          return {
            'vegetation': double.parse(match.group(1)!),
            'water': double.parse(match.group(2)!),
            'soil': double.parse(match.group(3)!),
          };
        }
      }

      malloc.free(imagePtr);
      malloc.free(jsonPtr);

      return null;
    } catch (e) {
      debugPrint('Error analyzing land features in native code: $e');
      return null;
    }
  }

  /// Analyze crop health from image (0-100 score)
  static double? analyzeCropHealth(Uint8List imageData, int width, int height) {
    if (imageData.length != width * height * 3) {
      debugPrint('Invalid image data size');
      return null;
    }

    try {
      final imagePtr = malloc<ffi.Uint8>(imageData.length);

      for (int i = 0; i < imageData.length; i++) {
        imagePtr[i] = imageData[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Float Function(ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Int32),
            double Function(ffi.Pointer<ffi.Uint8>, int, int)
          >('ffi_analyze_crop_health');

      final health = fn(imagePtr, width, height);

      malloc.free(imagePtr);

      return health;
    } catch (e) {
      debugPrint('Error analyzing crop health in native code: $e');
      return null;
    }
  }

  /// Enhance image for outdoor visibility
  ///
  /// Modifies imageData in place.
  static bool enhanceOutdoorImage(Uint8List imageData, int width, int height) {
    if (imageData.length != width * height * 3) {
      debugPrint('Invalid image data size');
      return false;
    }

    try {
      final imagePtr = malloc<ffi.Uint8>(imageData.length);

      for (int i = 0; i < imageData.length; i++) {
        imagePtr[i] = imageData[i];
      }

      final fn = ShambaARNative.lib
          .lookupFunction<
            ffi.Int32 Function(ffi.Pointer<ffi.Uint8>, ffi.Int32, ffi.Int32),
            int Function(ffi.Pointer<ffi.Uint8>, int, int)
          >('ffi_enhance_outdoor_image');

      final result = fn(imagePtr, width, height);

      if (result > 0) {
        // Copy enhanced data back
        for (int i = 0; i < imageData.length; i++) {
          imageData[i] = imagePtr[i];
        }
      }

      malloc.free(imagePtr);

      return result > 0;
    } catch (e) {
      debugPrint('Error enhancing image in native code: $e');
      return false;
    }
  }
}
