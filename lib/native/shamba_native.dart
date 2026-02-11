import 'dart:ffi' as ffi;
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Native C++ library for high-performance geospatial calculations
class ShambaARNative {
  static ffi.DynamicLibrary? _lib;

  /// Initialize the native library
  static void initialize() {
    if (_lib != null) return;

    try {
      if (Platform.isAndroid) {
        _lib = ffi.DynamicLibrary.open('libshamba_native.so');
      } else if (Platform.isIOS) {
        _lib = ffi.DynamicLibrary.process();
      } else {
        throw UnsupportedError('Platform not supported');
      }

      debugPrint('ShambaAR Native library loaded successfully');
    } catch (e) {
      debugPrint('Failed to load native library: $e');
      rethrow;
    }
  }

  /// Get the native library instance
  static ffi.DynamicLibrary get lib {
    if (_lib == null) {
      initialize();
    }
    return _lib!;
  }

  /// Get library version
  static int getVersion() {
    final fn = lib.lookupFunction<ffi.Int32 Function(), int Function()>(
      'ffi_get_version',
    );
    return fn();
  }
}
