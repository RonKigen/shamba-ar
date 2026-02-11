import 'package:hive_flutter/hive_flutter.dart';
import '../core/models.dart';

/// Database service for persistent storage using Hive
/// Stores land plots locally for offline-first operation
class DatabaseService {
  static const String _plotsBoxName = 'land_plots';
  static Box<Map>? _plotsBox;
  static bool _initialized = false;

  /// Initialize Hive database
  static Future<void> initialize() async {
    if (_initialized) return;

    await Hive.initFlutter();
    _plotsBox = await Hive.openBox<Map>(_plotsBoxName);
    _initialized = true;
  }

  /// Save a land plot to database
  static Future<void> savePlot(LandPlot plot) async {
    await _ensureInitialized();
    await _plotsBox!.put(plot.id, plot.toJson());
  }

  /// Get all saved plots
  static Future<List<LandPlot>> getAllPlots() async {
    await _ensureInitialized();

    final plots = <LandPlot>[];
    for (final json in _plotsBox!.values) {
      try {
        plots.add(LandPlot.fromJson(Map<String, dynamic>.from(json)));
      } catch (e) {
        // Skip corrupted entries
        continue;
      }
    }

    // Sort by date (newest first)
    plots.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return plots;
  }

  /// Get a plot by ID
  static Future<LandPlot?> getPlot(String id) async {
    await _ensureInitialized();

    final json = _plotsBox!.get(id);
    if (json == null) return null;

    try {
      return LandPlot.fromJson(Map<String, dynamic>.from(json));
    } catch (e) {
      return null;
    }
  }

  /// Update an existing plot
  static Future<void> updatePlot(LandPlot plot) async {
    await _ensureInitialized();
    await _plotsBox!.put(plot.id, plot.toJson());
  }

  /// Delete a plot
  static Future<void> deletePlot(String id) async {
    await _ensureInitialized();
    await _plotsBox!.delete(id);
  }

  /// Delete all plots
  static Future<void> deleteAllPlots() async {
    await _ensureInitialized();
    await _plotsBox!.clear();
  }

  /// Get total number of plots
  static Future<int> getPlotCount() async {
    await _ensureInitialized();
    return _plotsBox!.length;
  }

  /// Calculate total area of all plots
  static Future<double> getTotalArea() async {
    final plots = await getAllPlots();
    return plots.fold<double>(0.0, (sum, plot) => sum + plot.boundary.area);
  }

  /// Export all plots as JSON
  static Future<List<Map<String, dynamic>>> exportPlots() async {
    final plots = await getAllPlots();
    return plots.map((plot) => plot.toJson()).toList();
  }

  /// Import plots from JSON
  static Future<void> importPlots(List<Map<String, dynamic>> jsonList) async {
    await _ensureInitialized();

    for (final json in jsonList) {
      try {
        final plot = LandPlot.fromJson(json);
        await savePlot(plot);
      } catch (e) {
        // Skip invalid entries
        continue;
      }
    }
  }

  /// Ensure database is initialized
  static Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await initialize();
    }
  }

  /// Close database (call on app shutdown)
  static Future<void> close() async {
    if (_plotsBox != null && _plotsBox!.isOpen) {
      await _plotsBox!.close();
    }
    _initialized = false;
  }
}
