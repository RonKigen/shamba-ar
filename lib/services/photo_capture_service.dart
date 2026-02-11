import 'dart:io';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;

/// Service for capturing and managing photos as evidence for land plots
/// Supports both camera capture and gallery selection
class PhotoCaptureService {
  static final ImagePicker _picker = ImagePicker();
  static List<CameraDescription>? _cameras;

  /// Initialize camera system
  static Future<void> initialize() async {
    try {
      _cameras = await availableCameras();
    } catch (e) {
      print('Camera initialization error: $e');
      _cameras = [];
    }
  }

  /// Get list of available cameras
  static List<CameraDescription> get cameras => _cameras ?? [];

  /// Check if cameras are available
  static bool get hasCameras => _cameras != null && _cameras!.isNotEmpty;

  /// Capture a photo using the camera
  static Future<String?> capturePhoto({
    String? plotId,
    String? description,
  }) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (photo == null) return null;

      // Save to app directory
      return await _savePhoto(
        photo.path,
        plotId: plotId,
        description: description,
      );
    } catch (e) {
      print('Capture photo error: $e');
      return null;
    }
  }

  /// Select a photo from gallery
  static Future<String?> selectFromGallery({
    String? plotId,
    String? description,
  }) async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (photo == null) return null;

      // Save to app directory
      return await _savePhoto(
        photo.path,
        plotId: plotId,
        description: description,
      );
    } catch (e) {
      print('Select from gallery error: $e');
      return null;
    }
  }

  /// Capture multiple photos
  static Future<List<String>> captureMultiplePhotos({
    String? plotId,
    int maxImages = 10,
  }) async {
    try {
      final List<XFile> photos = await _picker.pickMultiImage(
        imageQuality: 85,
        limit: maxImages,
      );

      final savedPaths = <String>[];
      for (final photo in photos) {
        final savedPath = await _savePhoto(photo.path, plotId: plotId);
        if (savedPath != null) {
          savedPaths.add(savedPath);
        }
      }

      return savedPaths;
    } catch (e) {
      print('Capture multiple photos error: $e');
      return [];
    }
  }

  /// Save photo to app directory with metadata
  static Future<String?> _savePhoto(
    String sourcePath, {
    String? plotId,
    String? description,
  }) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${appDir.path}/photos');

      // Create photos directory if it doesn't exist
      if (!await photosDir.exists()) {
        await photosDir.create(recursive: true);
      }

      // Generate unique filename
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = path.extension(sourcePath);
      final plotPrefix = plotId != null ? '${plotId}_' : '';
      final fileName = '${plotPrefix}photo_$timestamp$extension';
      final targetPath = '${photosDir.path}/$fileName';

      // Copy file
      final sourceFile = File(sourcePath);
      await sourceFile.copy(targetPath);

      // Save metadata if description provided
      if (description != null) {
        await _savePhotoMetadata(targetPath, description);
      }

      return targetPath;
    } catch (e) {
      print('Save photo error: $e');
      return null;
    }
  }

  /// Save photo metadata to companion text file
  static Future<void> _savePhotoMetadata(
    String photoPath,
    String description,
  ) async {
    try {
      final metadataPath = '${photoPath}_metadata.txt';
      final file = File(metadataPath);
      await file.writeAsString(description);
    } catch (e) {
      print('Save metadata error: $e');
    }
  }

  /// Get all photos for a specific plot
  static Future<List<PhotoInfo>> getPhotosForPlot(String plotId) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${appDir.path}/photos');

      if (!await photosDir.exists()) {
        return [];
      }

      final files = photosDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.contains(plotId) && !f.path.endsWith('.txt'))
          .toList();

      final photos = <PhotoInfo>[];
      for (final file in files) {
        final stat = await file.stat();
        String? description;

        // Try to read metadata
        final metadataPath = '${file.path}_metadata.txt';
        final metadataFile = File(metadataPath);
        if (await metadataFile.exists()) {
          description = await metadataFile.readAsString();
        }

        photos.add(
          PhotoInfo(
            path: file.path,
            name: path.basename(file.path),
            size: stat.size,
            createdAt: stat.modified,
            description: description,
          ),
        );
      }

      // Sort by date (newest first)
      photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return photos;
    } catch (e) {
      print('Get photos for plot error: $e');
      return [];
    }
  }

  /// Get all photos
  static Future<List<PhotoInfo>> getAllPhotos() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${appDir.path}/photos');

      if (!await photosDir.exists()) {
        return [];
      }

      final files = photosDir
          .listSync()
          .whereType<File>()
          .where((f) => !f.path.endsWith('.txt'))
          .toList();

      final photos = <PhotoInfo>[];
      for (final file in files) {
        final stat = await file.stat();
        String? description;

        // Try to read metadata
        final metadataPath = '${file.path}_metadata.txt';
        final metadataFile = File(metadataPath);
        if (await metadataFile.exists()) {
          description = await metadataFile.readAsString();
        }

        photos.add(
          PhotoInfo(
            path: file.path,
            name: path.basename(file.path),
            size: stat.size,
            createdAt: stat.modified,
            description: description,
          ),
        );
      }

      // Sort by date (newest first)
      photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      return photos;
    } catch (e) {
      print('Get all photos error: $e');
      return [];
    }
  }

  /// Delete a photo
  static Future<bool> deletePhoto(String photoPath) async {
    try {
      // Delete photo file
      final photoFile = File(photoPath);
      if (await photoFile.exists()) {
        await photoFile.delete();
      }

      // Delete metadata file if exists
      final metadataPath = '${photoPath}_metadata.txt';
      final metadataFile = File(metadataPath);
      if (await metadataFile.exists()) {
        await metadataFile.delete();
      }

      return true;
    } catch (e) {
      print('Delete photo error: $e');
      return false;
    }
  }

  /// Delete all photos for a plot
  static Future<int> deletePhotosForPlot(String plotId) async {
    try {
      final photos = await getPhotosForPlot(plotId);
      int deletedCount = 0;

      for (final photo in photos) {
        if (await deletePhoto(photo.path)) {
          deletedCount++;
        }
      }

      return deletedCount;
    } catch (e) {
      print('Delete photos for plot error: $e');
      return 0;
    }
  }

  /// Get total storage used by photos
  static Future<int> getTotalStorageUsed() async {
    try {
      final photos = await getAllPhotos();
      return photos.fold<int>(0, (sum, photo) => sum + photo.size);
    } catch (e) {
      print('Get total storage error: $e');
      return 0;
    }
  }

  /// Clear all photos (use with caution!)
  static Future<bool> clearAllPhotos() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final photosDir = Directory('${appDir.path}/photos');

      if (await photosDir.exists()) {
        await photosDir.delete(recursive: true);
        return true;
      }

      return false;
    } catch (e) {
      print('Clear all photos error: $e');
      return false;
    }
  }
}

/// Information about a photo
class PhotoInfo {
  final String path;
  final String name;
  final int size;
  final DateTime createdAt;
  final String? description;

  PhotoInfo({
    required this.path,
    required this.name,
    required this.size,
    required this.createdAt,
    this.description,
  });

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get formattedDate {
    return '${createdAt.year}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')} '
        '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
  }
}
