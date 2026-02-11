import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'database_service.dart';

/// Service for exporting and importing land plot data
/// Supports JSON format with file sharing capabilities
class ExportImportService {
  /// Export all plots to a JSON file and share it
  static Future<bool> exportToFile() async {
    try {
      // Get plot data from database
      final plotsJson = await DatabaseService.exportPlots();

      if (plotsJson.isEmpty) {
        throw Exception('No plots to export');
      }

      // Create export data with metadata
      final exportData = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'plotCount': plotsJson.length,
        'plots': plotsJson,
      };

      // Convert to formatted JSON
      final jsonString = const JsonEncoder.withIndent('  ').convert(exportData);

      // Get temporary directory
      final tempDir = await getTemporaryDirectory();
      final fileName =
          'shamba_ar_plots_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File('${tempDir.path}/$fileName');

      // Write to file
      await file.writeAsString(jsonString);

      // Share the file
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'ShambaAR Plot Data Export',
        text: 'Exported ${plotsJson.length} land plots from ShambaAR',
      );

      return true;
    } catch (e) {
      print('Export error: $e');
      return false;
    }
  }

  /// Import plots from a JSON file
  static Future<ImportResult> importFromFile() async {
    try {
      // Pick a file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        return ImportResult(
          success: false,
          message: 'No file selected',
          importedCount: 0,
        );
      }

      // Read file content
      final file = File(result.files.first.path!);
      final jsonString = await file.readAsString();

      // Parse JSON
      final data = json.decode(jsonString) as Map<String, dynamic>;

      // Validate format
      if (!data.containsKey('plots') || !data.containsKey('version')) {
        return ImportResult(
          success: false,
          message: 'Invalid file format',
          importedCount: 0,
        );
      }

      // Extract plots
      final plotsList = data['plots'] as List;
      final plotsJson = plotsList.cast<Map<String, dynamic>>();

      // Import to database
      await DatabaseService.importPlots(plotsJson);

      return ImportResult(
        success: true,
        message: 'Successfully imported ${plotsJson.length} plots',
        importedCount: plotsJson.length,
      );
    } catch (e) {
      print('Import error: $e');
      return ImportResult(
        success: false,
        message: 'Import failed: $e',
        importedCount: 0,
      );
    }
  }

  /// Export to app documents directory (for backup)
  static Future<String?> exportToDocuments() async {
    try {
      // Get plot data
      final plotsJson = await DatabaseService.exportPlots();

      if (plotsJson.isEmpty) {
        return null;
      }

      // Create export data
      final exportData = {
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'plotCount': plotsJson.length,
        'plots': plotsJson,
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(exportData);

      // Get documents directory
      final docDir = await getApplicationDocumentsDirectory();
      final fileName =
          'shamba_ar_backup_${DateTime.now().millisecondsSinceEpoch}.json';
      final file = File('${docDir.path}/$fileName');

      // Write to file
      await file.writeAsString(jsonString);

      return file.path;
    } catch (e) {
      print('Export to documents error: $e');
      return null;
    }
  }

  /// Get list of backup files in documents directory
  static Future<List<BackupFile>> getBackupFiles() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final dir = Directory(docDir.path);

      final files = dir
          .listSync()
          .whereType<File>()
          .where(
            (f) => f.path.endsWith('.json') && f.path.contains('shamba_ar'),
          )
          .toList();

      final backups = <BackupFile>[];
      for (final file in files) {
        final stat = await file.stat();
        backups.add(
          BackupFile(
            path: file.path,
            name: file.path.split('/').last,
            size: stat.size,
            createdAt: stat.modified,
          ),
        );
      }

      // Sort by date (newest first)
      backups.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return backups;
    } catch (e) {
      print('Get backup files error: $e');
      return [];
    }
  }

  /// Delete a backup file
  static Future<bool> deleteBackup(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
        return true;
      }
      return false;
    } catch (e) {
      print('Delete backup error: $e');
      return false;
    }
  }
}

/// Result of an import operation
class ImportResult {
  final bool success;
  final String message;
  final int importedCount;

  ImportResult({
    required this.success,
    required this.message,
    required this.importedCount,
  });
}

/// Represents a backup file
class BackupFile {
  final String path;
  final String name;
  final int size;
  final DateTime createdAt;

  BackupFile({
    required this.path,
    required this.name,
    required this.size,
    required this.createdAt,
  });

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
