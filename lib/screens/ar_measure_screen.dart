import 'package:flutter/material.dart';
import 'ar_camera_screen.dart';

/// AR Measurement Entry Point
/// Redirects to production ARCameraScreen with native ARCore integration
class ARMeasureScreen extends StatelessWidget {
  const ARMeasureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Directly show the real ARCore camera screen
    return const ARCameraScreen();
  }
}
