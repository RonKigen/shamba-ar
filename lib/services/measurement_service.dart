import 'package:uuid/uuid.dart';
import '../core/models.dart';
import '../core/geometry_engine.dart';
import '../platform/ar_bridge.dart';
import 'database_service.dart';

/// Service for managing land measurements
/// Orchestrates AR tracking, point collection, and boundary creation
class MeasurementService {
  static const _uuid = Uuid();

  MeasurementSession? _currentSession;
  List<LandPlot> _savedPlots = [];
  bool _initialized = false;

  /// Initialize service and load plots from database
  Future<void> initialize() async {
    if (_initialized) return;

    await DatabaseService.initialize();
    _savedPlots = await DatabaseService.getAllPlots();
    _initialized = true;
  }

  /// Start a new measurement session
  Future<MeasurementSession> startSession() async {
    print('🔄 MeasurementService: Starting new measurement session...');

    // Initialize AR if not already done
    print('🔄 MeasurementService: Initializing ARCore...');
    final arResult = await ARBridge.initializeAR();
    if (!arResult.success) {
      print(
        '❌ MeasurementService: ARCore initialization failed: ${arResult.error}',
      );
      throw Exception('Failed to initialize AR: ${arResult.error}');
    }
    print('✅ MeasurementService: ARCore initialized successfully');

    // Start tracking
    print('🔄 MeasurementService: Starting AR tracking...');
    final trackingStarted = await ARBridge.startTracking();
    if (!trackingStarted) {
      print('❌ MeasurementService: AR tracking failed to start');
      throw Exception('Failed to start AR tracking');
    }
    print('✅ MeasurementService: AR tracking started successfully');

    _currentSession = MeasurementSession(
      id: _uuid.v4(),
      startedAt: DateTime.now(),
    );

    print(
      '✅ MeasurementService: Measurement session created with ID: ${_currentSession!.id}',
    );
    return _currentSession!;
  }

  /// Add a point to current session
  Future<MeasurementSession> addPoint() async {
    if (_currentSession == null) {
      throw Exception('No active measurement session');
    }

    final pointResult = await ARBridge.addPoint();
    if (!pointResult.success) {
      throw Exception('Failed to add point: ${pointResult.error}');
    }

    _currentSession = _currentSession!.addPoint(
      pointResult.point!,
      pointResult.accuracy!,
    );

    return _currentSession!;
  }

  /// Remove last point from current session
  Future<MeasurementSession> removeLastPoint() async {
    if (_currentSession == null) {
      throw Exception('No active measurement session');
    }

    _currentSession = _currentSession!.removeLastPoint();
    return _currentSession!;
  }

  /// Finish measurement and create land plot
  Future<LandPlot> finishMeasurement(String plotName) async {
    await _ensureInitialized();

    if (_currentSession == null) {
      throw Exception('No active measurement session');
    }

    if (_currentSession!.points.length < 3) {
      throw Exception('Need at least 3 points to create a boundary');
    }

    // Validate boundary
    final points2D = _currentSession!.points.map((p) => p.toPoint2D()).toList();
    final validation = GeometryEngine.validateBoundary(points2D);

    if (!validation.isValid) {
      throw Exception('Invalid boundary: ${validation.message}');
    }

    // Create boundary
    final boundary = Boundary(
      id: _uuid.v4(),
      name: plotName,
      points: _currentSession!.points,
      createdAt: DateTime.now(),
      accuracyScore: _calculateAccuracyScore(_currentSession!),
      type: BoundaryType.measurement,
    );

    // Create land plot
    final plot = LandPlot(
      id: _uuid.v4(),
      name: plotName,
      boundary: boundary,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    // Save to database
    await DatabaseService.savePlot(plot);
    _savedPlots.insert(0, plot); // Add to front of list

    // Stop tracking
    await ARBridge.stopTracking();
    _currentSession = null;

    return plot;
  }

  /// Cancel current measurement
  Future<void> cancelMeasurement() async {
    if (_currentSession != null) {
      await ARBridge.stopTracking();
      _currentSession = null;
    }
  }

  /// Delete a plot
  Future<bool> deletePlot(String id) async {
    await _ensureInitialized();

    final index = _savedPlots.indexWhere((plot) => plot.id == id);
    if (index != -1) {
      await DatabaseService.deletePlot(id);
      _savedPlots.removeAt(index);
      return true;
    }
    return false;
  }

  /// Get current session
  MeasurementSession? get currentSession => _currentSession;

  /// Get all saved plots
  List<LandPlot> get savedPlots => List.unmodifiable(_savedPlots);

  /// Get total area of all plots in acres
  double get totalArea {
    return _savedPlots.fold(
      0.0,
      (sum, plot) => sum + plot.boundary.areaInAcres,
    );
  }

  /// Get plot by ID
  LandPlot? getPlotById(String id) {
    try {
      return _savedPlots.firstWhere((plot) => plot.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Calculate accuracy score for session
  double _calculateAccuracyScore(MeasurementSession session) {
    if (session.accuracyHistory.isEmpty) return 0.0;

    final avgAccuracy = session.averageAccuracy;

    // Convert accuracy to score (0-1)
    // Better accuracy (lower meters) = higher score
    if (avgAccuracy < 1.0) return 1.0;
    if (avgAccuracy < 3.0) return 0.9;
    if (avgAccuracy < 5.0) return 0.75;
    if (avgAccuracy < 10.0) return 0.6;
    return 0.4;
  }

  /// Ensure service is initialized
  Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await initialize();
    }
  }
}
