import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import '../platform/ar_bridge.dart';
import '../core/geometry_engine.dart';
import '../services/measurement_service.dart';
import '../theme/app_theme.dart';
import '../widgets/boundary_ribbon_painter.dart';
import 'dart:math' as math;

/// Enhanced AR Measurement Screen with ARCore integration
/// Displays native ARCore camera view and handles boundary measurement
class ARCameraScreen extends StatefulWidget {
  const ARCameraScreen({super.key});

  @override
  State<ARCameraScreen> createState() => _ARCameraScreenState();
}

class _ARCameraScreenState extends State<ARCameraScreen> {
  final MeasurementService _measurementService = MeasurementService();

  bool _isInitialized = false;
  bool _isTracking = false;
  bool _isSurfaceReady = false; // CRITICAL: Track if ARCore surface is ready
  final List<Point3D> _collectedPoints = [];
  String _trackingState = 'Initializing...';
  String _accuracyStatus = 'Unknown';
  bool _hasPlaneDetected = false;
  Timer? _pollingTimer;
  StreamSubscription<AREvent>? _arEventSubscription; // Listen to AR events
  double _currentArea = 0.0; // Calculated polygon area in square meters
  String _areaDisplay = '0.0 m²'; // Formatted area display

  // Ribbon rendering state
  List<ProjectedPoint> _projectedPoints = [];
  Timer? _ribbonPollingTimer;
  Size _screenSize = Size.zero;

  // SURFACE DETECTION MOMENT: Critical transition states
  bool _isMeasurementMode = false; // Has surface been detected and calibrated?
  String _currentInstruction = 'Point camera at ground to detect surface';

  // Critical: Throttle hit testing to prevent ARCore overload
  DateTime _lastHitTest = DateTime(0);
  static const Duration _hitTestThrottle = Duration(milliseconds: 400);

  // Tracking stability requirements
  DateTime _trackingStableStart = DateTime(0);
  static const Duration _requiredStableTime = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();
    _initializeAR();
  }

  @override
  void dispose() {
    // CRITICAL: Cancel polling timer to prevent setState after dispose
    _pollingTimer?.cancel();
    _pollingTimer = null;
    _ribbonPollingTimer?.cancel();
    _ribbonPollingTimer = null;
    // Cancel AR event subscription
    _arEventSubscription?.cancel();
    _arEventSubscription = null;
    // Clean up measurement service
    _measurementService.cancelMeasurement();
    super.dispose();
  }

  Future<void> _initializeAR() async {
    try {
      debugPrint('🔄 ARCameraScreen: Starting AR initialization...');

      // Request camera permission BEFORE initializing ARCore
      final cameraStatus = await Permission.camera.request();

      if (cameraStatus.isDenied) {
        _showError('Camera permission denied. ARCore requires camera access.');
        return;
      }

      if (cameraStatus.isPermanentlyDenied) {
        _showPermissionDeniedDialog();
        return;
      }

      debugPrint('✅ ARCameraScreen: Camera permission granted');

      // Start measurement session (this initializes AR)
      debugPrint('🔄 ARCameraScreen: Starting measurement session...');
      await _measurementService.startSession();
      debugPrint('✅ ARCameraScreen: Measurement session started');

      // Start polling for tracking state
      _pollingTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        _updateTrackingState();
      });

      // NEW: Subscribe to AR events for drift detection and tracking changes
      _arEventSubscription = ARBridge.events.listen(
        _handleAREvent,
        onError: (error) {
          // Log AR event errors (non-critical)
          if (mounted) {
            debugPrint('⚠️ ARCameraScreen: AR event error: $error');
            _showError('AR event error: $error');
          }
        },
      );

      setState(() {
        _isInitialized = true;
      });
      debugPrint('✅ ARCameraScreen: UI marked as initialized');

      // Start ribbon projection polling (60 FPS for smooth rendering)
      _startRibbonPolling();

      // CRITICAL: Wait for AR surface to be ready before allowing measurements
      // Fixes "Invalid ray produced by view data!" error
      await Future.delayed(const Duration(milliseconds: 500));
      setState(() {
        _isSurfaceReady = true;
      });
      debugPrint('✅ ARCameraScreen: AR surface ready for measurements');
    } catch (e) {
      debugPrint('❌ ARCameraScreen: AR initialization failed: $e');
      final errorMsg = e.toString();

      if (errorMsg.contains('ARCore not installed')) {
        // ARCore not installed - show installation prompt
        if (mounted) {
          _showARCoreNotInstalledDialog();
        }
      } else {
        _showError('Failed to initialize AR: $e');
      }
    }
  }

  Future<void> _showARCoreNotInstalledDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppTheme.warningYellow),
            SizedBox(width: 8),
            Text('ARCore Required'),
          ],
        ),
        content: const Text(
          'This app requires Google Play Services for AR (ARCore) to function.\n\n'
          'Would you like to:\n'
          '• Install ARCore from Play Store\n'
          '• Continue with GPS-only mode (less accurate)',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Use GPS Only'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            child: const Text('Install ARCore'),
          ),
        ],
      ),
    );

    if (result == true) {
      // Open Play Store to install ARCore
      // For now, just show message
      _showMessage(
        'Please install "Google Play Services for AR" from Play Store',
      );
    }

    // Go back to home
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _showPermissionDeniedDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.error_outline, color: AppTheme.errorRed),
            SizedBox(width: 8),
            Text('Camera Permission Required'),
          ],
        ),
        content: const Text(
          'ARCore requires camera access to measure land.\n\n'
          'Please enable camera permission in Settings > Apps > ShambaAR > Permissions',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            child: const Text('Open Settings'),
          ),
        ],
      ),
    );

    if (result == true) {
      // Open app settings
      await openAppSettings();
    }

    // Go back to home
    if (mounted) {
      Navigator.pop(context);
    }
  }

  Future<void> _updateTrackingState() async {
    // CRITICAL: Prevent setState after dispose
    if (!mounted) return;

    // Get enhanced tracking state with failure reason
    final stateResult = await ARBridge.getTrackingState();
    final planeInfo = await ARBridge.getPlaneDetection();

    // Check mounted again after async call
    if (!mounted) return;

    // Parse tracking state - now a Map with state, failureReason, and message
    final int stateValue;
    final String? failureMessage;

    if (stateResult is Map) {
      stateValue = stateResult['state'] as int;
      failureMessage = stateResult['message'] as String?;
    } else {
      // Fallback for old format (just an int)
      stateValue = stateResult as int;
      failureMessage = null;
    }

    final state = TrackingState.values[stateValue];

    final wasTracking = _isTracking;
    final newIsTracking = state == TrackingState.normalTracking;

    setState(() {
      _isTracking = newIsTracking;
      _hasPlaneDetected = planeInfo.planesDetected > 0;

      // Track when stable tracking begins
      if (!wasTracking && newIsTracking) {
        _trackingStableStart = DateTime.now();
      } else if (!newIsTracking) {
        _trackingStableStart = DateTime(0); // Reset if tracking lost
      }

      // Provide detailed tracking guidance with outdoor-specific messages
      switch (state) {
        case TrackingState.notTracking:
          _trackingState = failureMessage ?? 'Lost tracking';
          break;
        case TrackingState.limitedTracking:
          // Use specific failure reason message from ARCore
          _trackingState = failureMessage ?? 'Finding features...';
          break;
        case TrackingState.normalTracking:
          if (_hasPlaneDetected) {
            final stabilityTime = DateTime.now()
                .difference(_trackingStableStart)
                .inMilliseconds;
            if (stabilityTime < _requiredStableTime.inMilliseconds) {
              _trackingState =
                  'Stabilizing... (${(stabilityTime / 1000).toStringAsFixed(1)}s)';
            } else {
              _trackingState = 'Ready (${planeInfo.planesDetected} planes)';
            }
          } else {
            _trackingState = 'Tracking (finding planes...)';
          }
          break;
      }

      _updateAccuracyStatus();
    });
  }

  /// Handle AR events from native side (drift detection, tracking changes)
  void _handleAREvent(AREvent event) {
    if (!mounted) return;

    switch (event.type) {
      case AREventType.driftDetected:
        // CRITICAL: Coordinate drift detected - measurements may be inaccurate
        final driftAmount = event.data?['driftAmount'] as double? ?? 0.0;
        final driftPercent = (driftAmount * 100).toStringAsFixed(1);

        _showDriftWarning(
          'Tracking drift detected ($driftPercent% change).\n\n'
          'The AR system has re-localized. Previous measurements may be less accurate.\n\n'
          'For best results:\n'
          '• Start a new measurement\n'
          '• Move camera more slowly\n'
          '• Ensure good lighting',
        );

        // Haptic feedback for critical alert
        HapticFeedback.heavyImpact();
        break;

      case AREventType.trackingStateChanged:
        // Tracking state changed - update UI
        final newState = event.data?['state'] as int?;
        if (newState != null) {
          setState(() {
            _isTracking = newState == TrackingState.normalTracking.index;
          });
        }
        break;

      case AREventType.planeDetected:
      case AREventType.planeUpdated:
        // CRITICAL MOMENT: Surface detection - Transform from scanning to measurement mode
        if (!_hasPlaneDetected && mounted) {
          _onSurfaceDetected(event.data as Map<String, dynamic>?);
        }
        break;

      case AREventType.accuracyChanged:
        // Accuracy changed - could warn if accuracy drops significantly
        final accuracyLevel = event.data?['level'] as int?;
        if (accuracyLevel != null &&
            accuracyLevel > 1 &&
            _collectedPoints.isNotEmpty) {
          _showMessage('Tracking accuracy decreased - move camera slowly');
        }
        break;

      case AREventType.groundReferenceSet:
        // Ground Zero calibration complete
        if (mounted) {
          _onGroundZeroCalibrated(event.data as Map<String, dynamic>?);
        }
        break;

      case AREventType.error:
        // AR system error
        _showError(event.data?['message'] as String? ?? 'AR system error');
        break;

      default:
        break;
    }
  }

  /// CRITICAL MOMENT: Surface detected - Transform from scanning to measurement mode
  /// This is THE most important UX transition in outdoor shamba measurement
  Future<void> _onSurfaceDetected(Map<String, dynamic>? data) async {
    // 1. HAPTIC PULSE - User needs strong outdoor feedback
    HapticFeedback.heavyImpact();

    // Wait 100ms then do it again for emphasis
    await Future.delayed(const Duration(milliseconds: 100));
    HapticFeedback.mediumImpact();

    setState(() {
      _hasPlaneDetected = true;
      _trackingState = '✓ Surface Locked';
      _currentInstruction = 'Establishing ground reference...';
    });

    // 2. VISUAL CONFIRMATION - High contrast success message
    _showSuccessMessage(
      '✓ Ground Surface Detected!',
      duration: const Duration(seconds: 2),
    );

    // 3. AUTO-CALIBRATE GROUND ZERO
    // Trigger native ground reference calibration
    try {
      final success = await ARBridge.setGroundReference();
      if (!success && mounted) {
        _showMessage('Ground calibration in progress...');
      }
    } catch (e) {
      // Non-critical error, continue
      _onGroundZeroCalibrated(null);
    }
  }

  /// Ground Zero calibrated - Enable measurement mode
  Future<void> _onGroundZeroCalibrated(Map<String, dynamic>? data) async {
    // Strong confirmation haptic
    HapticFeedback.heavyImpact();

    setState(() {
      _isMeasurementMode = true;
      _currentInstruction = 'Walk to the first corner and tap to add point';
    });

    // High-contrast actionable message
    _showSuccessMessage(
      '🎯 Ready to Measure!\nWalk to first corner',
      duration: const Duration(seconds: 3),
    );
  }

  /// Show success message with green background
  void _showSuccessMessage(String message, {Duration? duration}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.successGreen,
        duration: duration ?? const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  /// Show drift warning dialog with options
  Future<void> _showDriftWarning(String message) async {
    final shouldContinue = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              color: AppTheme.errorRed,
              size: 28,
            ),
            SizedBox(width: 8),
            Expanded(child: Text('Tracking Drift Detected')),
          ],
        ),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue Anyway'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, false),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryGreen,
            ),
            child: const Text('Start Fresh'),
          ),
        ],
      ),
    );

    if (shouldContinue == false) {
      // User chose to start fresh
      await _cancelMeasurement();
    }
  }

  /// Start polling for projected points (for ribbon rendering)
  void _startRibbonPolling() {
    _ribbonPollingTimer?.cancel();
    _ribbonPollingTimer = Timer.periodic(
      const Duration(milliseconds: 100), // 10 FPS to prevent crashes
      (_) => _updateProjectedPoints(),
    );
  }

  /// Update projected points for ribbon painter
  Future<void> _updateProjectedPoints() async {
    if (!mounted || !_isInitialized || _screenSize == Size.zero) return;

    try {
      final result = await ARBridge.getProjectedPoints(
        _screenSize.width,
        _screenSize.height,
      );

      if (mounted) {
        setState(() {
          _projectedPoints = result.points;
        });

        // DEBUG: Log ribbon render state
        if (_projectedPoints.isNotEmpty) {
          debugPrint('🎨 Ribbons rendering: ${_projectedPoints.length} points');
        }
      }
    } catch (e) {
      // Ignore projection errors (non-critical)
      debugPrint('⚠️ Projection error: $e');
    }
  }

  /// Calculate Euclidean distance between two 3D points
  double _calculate3DDistance(ProjectedPoint p1, ProjectedPoint p2) {
    final dx = p2.worldX - p1.worldX;
    final dy = p2.worldY - p1.worldY;
    final dz = p2.worldZ - p1.worldZ;
    return math.sqrt(dx * dx + dy * dy + dz * dz);
  }

  Future<void> _addPoint() async {
    final now = DateTime.now();

    // RULE #0: NEVER attempt measurement until AR surface is ready
    if (!_isSurfaceReady) {
      _showMessage('AR view initializing... please wait');
      return;
    }

    // CRITICAL: Throttle hit tests to prevent ARCore overload
    if (now.difference(_lastHitTest) < _hitTestThrottle) {
      _showMessage('Please wait between measurements (prevents AR overload)');
      return;
    }

    final stateResult = await ARBridge.getTrackingState();
    final planeInfo = await ARBridge.getPlaneDetection();

    // Parse tracking state - now a Map with state, failureReason, and message
    final int stateValue;
    final String? failureMessage;

    if (stateResult is Map) {
      stateValue = stateResult['state'] as int;
      failureMessage = stateResult['message'] as String?;
    } else {
      // Fallback for old format (just an int)
      stateValue = stateResult as int;
      failureMessage = null;
    }

    final state = TrackingState.values[stateValue];

    // RULE #1: NEVER hit-test unless tracking is stable
    if (state != TrackingState.normalTracking) {
      switch (state) {
        case TrackingState.notTracking:
          _showMessage(
            failureMessage ??
                'Lost tracking. Point camera at textured surfaces',
          );
          break;
        case TrackingState.limitedTracking:
          _showMessage(
            failureMessage ?? 'Move camera slowly to find visual features',
          );
          break;
        case TrackingState.normalTracking:
          // This case should never be reached due to the if condition above
          break;
      }
      return;
    }

    // RULE #2: Require minimum stability time
    final stabilityTime = now.difference(_trackingStableStart);
    if (stabilityTime < _requiredStableTime) {
      final remaining =
          (_requiredStableTime.inMilliseconds - stabilityTime.inMilliseconds) /
          1000;
      _showMessage(
        'Stabilizing tracking... ${remaining.toStringAsFixed(1)}s remaining',
      );
      return;
    }

    // RULE #3: Require plane detection
    if (!_hasPlaneDetected || planeInfo.planesDetected == 0) {
      _showMessage('Point camera at the ground to detect surface');
      return;
    }

    // Record throttling timestamp BEFORE attempt
    _lastHitTest = now;

    try {
      // Add point using measurement service (which uses ARBridge)
      final session = await _measurementService.addPoint();

      setState(() {
        _collectedPoints.clear();
        _collectedPoints.addAll(session.points);
        _updateAccuracyStatus();
        _calculateArea(); // NEW: Calculate polygon area
      });

      // Haptic feedback
      HapticFeedback.mediumImpact();

      // DEBUG: Confirm anchor added
      debugPrint(
        '✅ Point ${_collectedPoints.length} added - Ribbons should start rendering',
      );

      _showMessage('Point ${_collectedPoints.length} added successfully!');
    } catch (e) {
      if (e.toString().contains('No point hit') ||
          e.toString().contains('NO_SURFACE_HIT')) {
        _showMessage('No surface detected. Point camera at flat ground');
      } else if (e.toString().contains('Invalid depth') ||
          e.toString().contains('DEPTH_NOT_READY')) {
        _showMessage('Depth not ready. Wait a moment and try again');
      } else if (e.toString().contains('NOT_TRACKING')) {
        _showMessage(
          'Tracking lost. Move camera slowly over textured surfaces',
        );
      } else if (e.toString().contains('NO_PLANES')) {
        _showMessage('No ground plane found. Point camera at the ground');
      } else {
        _showError('Measurement failed: ${e.toString()}');
      }
    }
  }

  /// Calculate polygon area using Shoelace formula
  /// Works correctly for non-self-intersecting polygons
  void _calculateArea() {
    if (_collectedPoints.length < 3) {
      _currentArea = 0.0;
      _areaDisplay = '0.0 m²';
      return;
    }

    // Use Shoelace formula for polygon area in 2D (XZ plane - ground plane)
    double area = 0.0;
    for (int i = 0; i < _collectedPoints.length; i++) {
      final current = _collectedPoints[i];
      final next = _collectedPoints[(i + 1) % _collectedPoints.length];

      // Cross product: x1*z2 - x2*z1 (using X-Z plane, Y is up)
      area += (current.x * next.z) - (next.x * current.z);
    }

    _currentArea = (area / 2.0).abs(); // Take absolute value and divide by 2

    // Format display based on size
    if (_currentArea < 1.0) {
      // Small areas: show in m² with 2 decimals
      _areaDisplay = '${_currentArea.toStringAsFixed(2)} m²';
    } else if (_currentArea < 10000) {
      // Medium areas: show in m² with 1 decimal
      _areaDisplay = '${_currentArea.toStringAsFixed(1)} m²';
    } else {
      // Large areas: show in hectares  (1 hectare = 10,000 m²)
      final hectares = _currentArea / 10000;
      _areaDisplay =
          '${hectares.toStringAsFixed(2)} ha (${(_currentArea).toStringAsFixed(0)} m²)';
    }
  }

  void _updateAccuracyStatus() {
    // Calculate accuracy based on AR tracking state and point count
    if (!_isTracking) {
      _accuracyStatus = 'Poor';
    } else if (_hasPlaneDetected && _collectedPoints.length >= 3) {
      _accuracyStatus = 'Excellent';
    } else if (_hasPlaneDetected) {
      _accuracyStatus = 'Good';
    } else {
      _accuracyStatus = 'Fair';
    }
  }

  Future<void> _undoLastPoint() async {
    if (_collectedPoints.isEmpty) return;

    try {
      final session = await _measurementService.removeLastPoint();

      setState(() {
        _collectedPoints.clear();
        _collectedPoints.addAll(session.points);
        _updateAccuracyStatus();
        _calculateArea(); // NEW: Recalculate area after undo
      });

      HapticFeedback.lightImpact();
      _showMessage('Last point removed');
    } catch (e) {
      _showError('Failed to remove point: $e');
    }
  }

  Future<void> _finishMeasurement() async {
    if (_collectedPoints.length < 3) {
      _showMessage('Add at least 3 points to create a boundary');
      return;
    }

    // Prompt for plot name
    final plotName = await showDialog<String>(
      context: context,
      builder: (context) {
        final controller = TextEditingController(
          text: 'Plot ${DateTime.now().toString().split(' ')[0]}',
        );
        return AlertDialog(
          title: const Text('Save Measurement'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'Plot Name',
              hintText: 'Enter a name for this plot',
            ),
            autofocus: true,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (plotName == null || plotName.isEmpty) return;

    try {
      // Finish measurement and create plot
      final plot = await _measurementService.finishMeasurement(plotName);

      // Navigate to results
      if (mounted) {
        Navigator.pushReplacementNamed(
          context,
          '/measurement-results',
          arguments: plot.boundary,
        );
      }
    } catch (e) {
      _showError('Failed to finish measurement: $e');
    }
  }

  Future<void> _cancelMeasurement() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Measurement'),
        content: const Text(
          'Are you sure you want to cancel? All collected points will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continue'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Measurement'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _measurementService.cancelMeasurement();
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 2)),
    );
  }

  void _showError(String error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error),
        backgroundColor: AppTheme.errorRed,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Capture screen size for projection
    _screenSize = MediaQuery.of(context).size;

    return Scaffold(
      body: Stack(
        children: [
          // Native ARCore Camera View
          if (_isInitialized)
            const AndroidView(
              viewType: 'com.shamba.ar/arcore_view',
              layoutDirection: TextDirection.ltr,
              creationParamsCodec: StandardMessageCodec(),
            )
          else
            Container(
              color: Colors.black,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppTheme.accentGreen),
                    SizedBox(height: 16),
                    Text(
                      'Initializing AR Camera...',
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ),
            ),

          // Visual Ribbons Overlay (3D boundary lines)
          if (_isInitialized && _projectedPoints.isNotEmpty)
            Positioned.fill(
              child: CustomPaint(
                painter: BoundaryRibbonPainter(
                  projectedPoints: _projectedPoints,
                  ghostLineEnd:
                      _collectedPoints.isNotEmpty && _isMeasurementMode
                      ? Offset(_screenSize.width / 2, _screenSize.height / 2)
                      : null,
                  shouldClose: _collectedPoints.length >= 3,
                  isTrackingStable: _isTracking,
                ),
                child: Container(), // DEBUG: Empty container to force repaint
              ),
            ),

          // Distance Labels Overlay
          if (_isInitialized && _projectedPoints.length >= 2)
            ..._buildDistanceLabels(),

          // Instruction Banner (adaptive based on tracking state)
          if (_isInitialized)
            Positioned(
              top: 100,
              left: 16,
              right: 16,
              child: _buildInstructionBanner(),
            ),

          // Top Status Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.black.withOpacity(0.7), Colors.transparent],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: _cancelMeasurement,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: _getStatusColor(_trackingState),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _getStatusIcon(_trackingState),
                                  color: Colors.white,
                                  size: 16,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    _trackingState,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Points: ${_collectedPoints.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    // NEW: Show area when 3+ points collected
                    if (_collectedPoints.length >= 3) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.square_foot,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Area: $_areaDisplay',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'Accuracy: $_accuracyStatus',
                      style: TextStyle(
                        color: _getAccuracyColor(_accuracyStatus),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Center Crosshair - Shows plane detection and tracking status
          Center(
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.5),
                    blurRadius: 16,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Icon(
                // Changes icon based on state
                !_hasPlaneDetected
                    ? Icons
                          .search // Searching for planes
                    : _isMeasurementMode
                    ? Icons
                          .my_location // Ready to measure
                    : Icons.add, // Ready to add first point
                size: 56,
                color: !_hasPlaneDetected
                    ? AppTheme
                          .warningYellow // Yellow = still scanning
                    : _isMeasurementMode
                    ? AppTheme
                          .successGreen // Green = ready!
                    : (_isTracking
                          ? AppTheme.accentGreen
                          : Colors.white.withOpacity(0.5)),
              ),
            ),
          ),

          // Bottom Controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  children: [
                    // BIG PROMINENT INSTRUCTIONS - Hard to miss
                    if (!_hasPlaneDetected)
                      Container(
                        padding: const EdgeInsets.all(16),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: AppTheme.warningYellow,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.visibility,
                                  color: Colors.black87,
                                  size: 28,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'Scanning for ground...',
                                    style: TextStyle(
                                      color: Colors.black87,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              '1. Point camera DOWN at the ground\n'
                              '2. Move device SLOWLY in circles\n'
                              '3. Wait for green "Ready" indicator',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 8),
                            LinearProgressIndicator(
                              backgroundColor: Colors.black26,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppTheme.primaryGreen,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Control Buttons
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Undo Button
                        IconButton(
                          icon: const Icon(Icons.undo, size: 32),
                          color: _collectedPoints.isNotEmpty
                              ? Colors.white
                              : Colors.white.withOpacity(0.3),
                          onPressed: _collectedPoints.isNotEmpty
                              ? _undoLastPoint
                              : null,
                        ),

                        // Add Point Button - ENHANCED with measurement mode glow
                        GestureDetector(
                          onTap: _addPoint,
                          child: Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              // Special color for measurement mode
                              color: _isMeasurementMode
                                  ? AppTheme.successGreen
                                  : (_isTracking
                                        ? AppTheme.accentGreen
                                        : Colors.grey),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  // Enhanced glow in measurement mode
                                  color: _isMeasurementMode
                                      ? AppTheme.successGreen.withOpacity(0.8)
                                      : (_isTracking
                                            ? AppTheme.accentGreen.withOpacity(
                                                0.5,
                                              )
                                            : Colors.transparent),
                                  blurRadius: _isMeasurementMode ? 30 : 20,
                                  spreadRadius: _isMeasurementMode ? 8 : 5,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isMeasurementMode
                                  ? Icons
                                        .add_location_alt // Different icon for measurement mode
                                  : Icons.add_location,
                              size: 40,
                              color: Colors.white,
                            ),
                          ),
                        ),

                        // Finish Button
                        IconButton(
                          icon: const Icon(Icons.check, size: 32),
                          color: _collectedPoints.length >= 3
                              ? AppTheme.successGreen
                              : Colors.white.withOpacity(0.3),
                          onPressed: _collectedPoints.length >= 3
                              ? _finishMeasurement
                              : null,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String state) {
    if (state.contains('Lost tracking')) {
      return AppTheme.errorRed;
    } else if (state.contains('Finding features')) {
      return AppTheme.warningYellow;
    } else if (state.contains('Tracking')) {
      return AppTheme.successGreen;
    } else {
      switch (state) {
        case 'TRACKING':
          return AppTheme.successGreen;
        case 'PAUSED':
          return AppTheme.warningYellow;
        case 'STOPPED':
          return AppTheme.errorRed;
        default:
          return Colors.grey;
      }
    }
  }

  IconData _getStatusIcon(String state) {
    if (state.contains('Lost tracking')) {
      return Icons.error;
    } else if (state.contains('Finding features')) {
      return Icons.search;
    } else if (state.contains('Tracking')) {
      return Icons.check_circle;
    } else {
      switch (state) {
        case 'TRACKING':
          return Icons.check_circle;
        case 'PAUSED':
          return Icons.pause_circle;
        case 'STOPPED':
          return Icons.error;
        default:
          return Icons.info;
      }
    }
  }

  Color _getAccuracyColor(String accuracy) {
    switch (accuracy) {
      case 'Excellent':
        return AppTheme.successGreen;
      case 'Good':
        return AppTheme.accentGreen;
      case 'Fair':
        return AppTheme.warningYellow;
      case 'Poor':
        return AppTheme.errorRed;
      default:
        return Colors.white;
    }
  }

  /// Build floating distance labels between boundary points
  /// Shows real-time distance in meters for each segment
  List<Widget> _buildDistanceLabels() {
    final labels = <Widget>[];

    for (int i = 0; i < _projectedPoints.length - 1; i++) {
      final start = _projectedPoints[i];
      final end = _projectedPoints[i + 1];

      // Only show label if both points visible
      if (!start.visible || !end.visible) continue;

      // Calculate 3D distance
      final distance = _calculate3DDistance(start, end);

      // Calculate midpoint for label position
      final midX = (start.screenX + end.screenX) / 2;
      final midY = (start.screenY + end.screenY) / 2;

      // Format distance
      final distanceText = distance < 1.0
          ? '${(distance * 100).toStringAsFixed(0)} cm'
          : '${distance.toStringAsFixed(1)} m';

      labels.add(
        Positioned(
          left: midX - 40, // Center the label (approximate width = 80)
          top: midY - 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.accentGreen, width: 1),
            ),
            child: Text(
              distanceText,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      );
    }

    // Add closing segment label if polygon closed
    if (_collectedPoints.length >= 3 && _projectedPoints.length >= 3) {
      final start = _projectedPoints.last;
      final end = _projectedPoints.first;

      if (start.visible && end.visible) {
        final distance = _calculate3DDistance(start, end);
        final midX = (start.screenX + end.screenX) / 2;
        final midY = (start.screenY + end.screenY) / 2;

        final distanceText = distance < 1.0
            ? '${(distance * 100).toStringAsFixed(0)} cm'
            : '${distance.toStringAsFixed(1)} m';

        labels.add(
          Positioned(
            left: midX - 40,
            top: midY - 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.successGreen.withOpacity(0.9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                distanceText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      }
    }

    return labels;
  }

  /// Build adaptive instruction banner based on tracking state
  Widget _buildInstructionBanner() {
    String title;
    String subtitle;
    Color backgroundColor;
    IconData icon;

    if (_trackingState.contains('Lost tracking')) {
      title = 'Lost Tracking';
      subtitle = 'Point camera at textured surfaces with good lighting';
      backgroundColor = AppTheme.errorRed;
      icon = Icons.error_outline;
    } else if (_trackingState.contains('Finding features')) {
      title = 'Scanning Environment';
      subtitle = 'Move camera slowly to find visual features';
      backgroundColor = AppTheme.warningYellow;
      icon = Icons.search;
    } else if (_trackingState.contains('Stabilizing')) {
      title = 'Stabilizing Tracking';
      subtitle = 'Hold steady - preventing AR overload for better accuracy';
      backgroundColor = AppTheme.accentGreen;
      icon = Icons.timer;
    } else if (!_hasPlaneDetected) {
      // SCANNING MODE: Looking for ground surface
      title = '📡 Scanning Ground';
      subtitle = 'Point camera at ground and wave slowly over soil/grass';
      backgroundColor = AppTheme.primaryGreen;
      icon = Icons.camera_alt;
    } else if (_hasPlaneDetected && !_isMeasurementMode) {
      // TRANSITION: Surface found, calibrating...
      title = '⚙️ Calibrating Ground Zero';
      subtitle = 'Establishing reference plane for accurate measurements';
      backgroundColor = AppTheme.accentGreen;
      icon = Icons.settings;
    } else if (_isMeasurementMode && _collectedPoints.isEmpty) {
      // MEASUREMENT MODE: Ready for first point
      title = '🎯 Ready to Measure!';
      subtitle = _currentInstruction;
      backgroundColor = AppTheme.successGreen;
      icon = Icons.add_location;
    } else if (_collectedPoints.isNotEmpty && _collectedPoints.length < 3) {
      // ACTIVE MEASURING: Need more points
      title = 'Point ${_collectedPoints.length} Added';
      subtitle =
          'Walk to next corner (need ${3 - _collectedPoints.length} more)';
      backgroundColor = AppTheme.accentGreen;
      icon = Icons.timeline;
    } else if (_collectedPoints.length >= 3) {
      // READY TO COMPLETE: Can finish now
      title = '✓ Boundary Ready';
      subtitle = 'Add more corners or tap ✓ to finish';
      backgroundColor = AppTheme.successGreen;
      icon = Icons.check_circle;
    } else {
      // Fallback: Don't show banner
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: backgroundColor.withOpacity(0.95),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
