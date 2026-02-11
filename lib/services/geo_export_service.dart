import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/models.dart';
import '../core/geometry_engine.dart';

/// GeoJSON and DXF export service
/// Converts AR measurements to industry-standard formats
class GeoExportService {
  /// Export to GeoJSON format
  /// Used by: OpenStreetMap, QGIS, Mapbox, Leaflet, Government GIS
  Future<File> exportToGeoJSON(
    LandPlot plot, {
    double? centerLatitude,
    double? centerLongitude,
  }) async {
    // Convert AR local coordinates to GPS if center point provided
    final features = <Map<String, dynamic>>[];

    final coordinates = _convertToGeoCoordinates(
      plot.boundary.points,
      centerLatitude,
      centerLongitude,
    );

    // Close the polygon (first point = last point)
    final closedCoordinates = [...coordinates, coordinates.first];

    final feature = {
      'type': 'Feature',
      'properties': {
        'name': plot.name,
        'area_m2': plot.boundary.area,
        'perimeter_m': plot.boundary.perimeter,
        'measurement_date': plot.createdAt.toIso8601String(),
        'accuracy': plot.boundary.accuracyScore,
        'point_count': plot.boundary.points.length,
        'app': 'ShambaAR',
        'version': '1.0.0',
      },
      'geometry': {
        'type': 'Polygon',
        'coordinates': [closedCoordinates],
      },
    };

    features.add(feature);

    final geoJson = {
      'type': 'FeatureCollection',
      'metadata': {
        'generated_by': 'ShambaAR',
        'date': DateTime.now().toIso8601String(),
        'coordinate_system': centerLatitude != null ? 'WGS84' : 'Local AR',
      },
      'features': features,
    };

    // Write to file
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/geojson_${plot.id}.json');
    await file.writeAsString(jsonEncode(geoJson));

    return file;
  }

  /// Export to DXF format (AutoCAD exchange format)
  /// Used by: Surveyors, Engineers, Architects, Land planners
  Future<File> exportToDXF(LandPlot plot) async {
    final dxf = StringBuffer();

    // DXF Header
    dxf.writeln('0');
    dxf.writeln('SECTION');
    dxf.writeln('2');
    dxf.writeln('HEADER');
    dxf.writeln('9');
    dxf.writeln('\$ACADVER');
    dxf.writeln('1');
    dxf.writeln('AC1015'); // AutoCAD 2000 format
    dxf.writeln('0');
    dxf.writeln('ENDSEC');

    // Tables section
    dxf.writeln('0');
    dxf.writeln('SECTION');
    dxf.writeln('2');
    dxf.writeln('TABLES');
    dxf.writeln('0');
    dxf.writeln('TABLE');
    dxf.writeln('2');
    dxf.writeln('LAYER');
    dxf.writeln('0');
    dxf.writeln('LAYER');
    dxf.writeln('2');
    dxf.writeln('BOUNDARY');
    dxf.writeln('70');
    dxf.writeln('0');
    dxf.writeln('62');
    dxf.writeln('7'); // White color
    dxf.writeln('6');
    dxf.writeln('CONTINUOUS');
    dxf.writeln('0');
    dxf.writeln('ENDTAB');
    dxf.writeln('0');
    dxf.writeln('ENDSEC');

    // Entities section - The actual geometry
    dxf.writeln('0');
    dxf.writeln('SECTION');
    dxf.writeln('2');
    dxf.writeln('ENTITIES');

    // Add LWPOLYLINE (lightweight polyline)
    dxf.writeln('0');
    dxf.writeln('LWPOLYLINE');
    dxf.writeln('8');
    dxf.writeln('BOUNDARY'); // Layer name
    dxf.writeln('90');
    dxf.writeln(
      '${plot.boundary.points.length + 1}',
    ); // Number of vertices (closed)
    dxf.writeln('70');
    dxf.writeln('1'); // Closed polyline flag

    // Add vertices
    for (final point in plot.boundary.points) {
      dxf.writeln('10');
      dxf.writeln('${point.x}'); // X coordinate
      dxf.writeln('20');
      dxf.writeln('${point.z}'); // Z coordinate (DXF Y is our Z)
    }

    // Close the polygon
    final firstPoint = plot.boundary.points.first;
    dxf.writeln('10');
    dxf.writeln('${firstPoint.x}');
    dxf.writeln('20');
    dxf.writeln('${firstPoint.z}');

    // Add TEXT annotation with metadata
    dxf.writeln('0');
    dxf.writeln('TEXT');
    dxf.writeln('8');
    dxf.writeln('BOUNDARY');
    dxf.writeln('10');
    dxf.writeln('0.0'); // Insertion point X
    dxf.writeln('20');
    dxf.writeln('0.0'); // Insertion point Y
    dxf.writeln('40');
    dxf.writeln('2.0'); // Text height
    dxf.writeln('1');
    dxf.writeln(
      '${plot.name} - Area: ${plot.boundary.area.toStringAsFixed(2)}m²',
    );

    // End entities section
    dxf.writeln('0');
    dxf.writeln('ENDSEC');

    // EOF
    dxf.writeln('0');
    dxf.writeln('EOF');

    // Write to file
    final directory = await getApplicationDocumentsDirectory();
    final file = File('${directory.path}/dxf_${plot.id}.dxf');
    await file.writeAsString(dxf.toString());

    return file;
  }

  /// Export and share GeoJSON
  Future<void> shareGeoJSON(
    LandPlot plot, {
    double? centerLatitude,
    double? centerLongitude,
  }) async {
    final file = await exportToGeoJSON(
      plot,
      centerLatitude: centerLatitude,
      centerLongitude: centerLongitude,
    );

    await Share.shareXFiles(
      [XFile(file.path)],
      text:
          'Land measurement: ${plot.name} (${plot.boundary.area.toStringAsFixed(2)}m²)',
      subject: 'ShambaAR - ${plot.name}',
    );
  }

  /// Export and share DXF
  Future<void> shareDXF(LandPlot plot) async {
    final file = await exportToDXF(plot);

    await Share.shareXFiles(
      [XFile(file.path)],
      text:
          'AutoCAD file: ${plot.name} (${plot.boundary.area.toStringAsFixed(2)}m²)',
      subject: 'ShambaAR - ${plot.name} (DXF)',
    );
  }

  /// Convert AR local coordinates to GPS coordinates (approximate)
  /// Uses simple offset from center point
  List<List<double>> _convertToGeoCoordinates(
    List<Point3D> arPoints,
    double? centerLat,
    double? centerLng,
  ) {
    if (centerLat == null || centerLng == null) {
      // No GPS reference, use local coordinates
      return arPoints.map((p) => [p.x, p.z]).toList();
    }

    // Convert meters to degrees using proper geodetic formulas
    // 1 degree latitude ≈ 111,111 meters
    // 1 degree longitude ≈ 111,111 * cos(latitude) meters
    final latMetersPerDegree = 111111.0;
    final lngMetersPerDegree = 111111.0 * math.cos(centerLat * math.pi / 180.0);

    return arPoints.map((p) {
      final lat = centerLat + (p.z / latMetersPerDegree);
      final lng = centerLng + (p.x / lngMetersPerDegree);
      return [lng, lat]; // GeoJSON is [longitude, latitude]
    }).toList();
  }

  /// Get all export formats for a plot
  Future<List<File>> exportAll(
    LandPlot plot, {
    double? centerLatitude,
    double? centerLongitude,
  }) async {
    final files = <File>[];

    // Export GeoJSON
    files.add(
      await exportToGeoJSON(
        plot,
        centerLatitude: centerLatitude,
        centerLongitude: centerLongitude,
      ),
    );

    // Export DXF
    files.add(await exportToDXF(plot));

    return files;
  }
}
