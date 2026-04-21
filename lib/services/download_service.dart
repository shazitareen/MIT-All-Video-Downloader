import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:gal/gal.dart';
import '../models/download_item.dart';

typedef ProgressCallback = void Function(double progress);

class DownloadService {
  final Dio _dio = Dio();
  final _uuid = const Uuid();

  static const String _boxName = 'downloads';

  Future<Box<DownloadItem>> get _box async =>
      Hive.openBox<DownloadItem>(_boxName);

  // ── Permissions ──────────────────────────────────────────────────────────

  /// Requests the correct storage permission based on Android version.
  ///
  /// Android < 10  → WRITE_EXTERNAL_STORAGE
  /// Android 10-12 → WRITE_EXTERNAL_STORAGE (still valid)
  /// Android 13+   → READ_MEDIA_VIDEO  (new granular media permission)
  Future<bool> requestPermissions() async {
    if (!Platform.isAndroid) return true;

    final deviceInfo = DeviceInfoPlugin();
    final androidInfo = await deviceInfo.androidInfo;
    final sdkInt = androidInfo.version.sdkInt;

    if (sdkInt >= 33) {
      // Android 13+ (Target SDK 33+)
      // Note: On Android 13+, Permission.storage is effectively ignored for media access.
      // We must request Permission.videos.
      final status = await Permission.videos.request();
      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }
      return status.isGranted;
    } else {
      // Android 12 and below
      final status = await Permission.storage.request();
      if (status.isPermanentlyDenied) {
        await openAppSettings();
      }
      return status.isGranted;
    }
  }

  // Deprecated _parseSdkInt as we use multi-permission request for robustness

  // ── Directory ────────────────────────────────────────────────────────────

  Future<Directory> _getDownloadDir() async {
    if (Platform.isAndroid) {
      // Use the public Movies directory which is more stable on modern Android
      final dirs = await getExternalStorageDirectories(type: StorageDirectory.movies);
      if (dirs != null && dirs.isNotEmpty) {
        final dir = Directory('${dirs.first.path}/HDVideoSaver');
        if (!await dir.exists()) await dir.create(recursive: true);
        return dir;
      }
      
      // Fallback to internal app directory if all else fails
      final dir = await getApplicationDocumentsDirectory();
      return Directory('${dir.path}/Downloads');
    } else {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/HDVideoSaver/Downloads');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir;
    }
  }

  // ── Download ─────────────────────────────────────────────────────────────

  Future<DownloadItem?> downloadVideo({
    required String downloadUrl,
    required String originalUrl,
    required String platform,
    required String title,
    String? thumbnailUrl,
    String quality = 'HD',
    ProgressCallback? onProgress,
  }) async {
    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw DownloadException(
          'Storage permission denied. Please grant permission in Settings.');
    }

    final dir = await _getDownloadDir();
    final id = _uuid.v4();
    final safeTitle = title
        .replaceAll(RegExp(r'[^\w\s\-]'), '')
        .trim()
        .replaceAll(RegExp(r'\s+'), '_');
    
    // Truncate title to 50 chars to avoid "OS Error: File name too long"
    final truncatedTitle = safeTitle.length > 50 ? safeTitle.substring(0, 50) : safeTitle;

    final fileName =
        '${platform}_${truncatedTitle.isEmpty ? id : truncatedTitle}_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final filePath = '${dir.path}/$fileName';

    try {
      bool hasContentLength = false;

      await _dio.download(
        downloadUrl,
        filePath,
        onReceiveProgress: (received, total) {
          if (total > 0) {
            hasContentLength = true;
            onProgress?.call(received / total);
          } else if (!hasContentLength) {
            // No Content-Length header: show indeterminate progress
            // Cycle between 0.05 and 0.95 to signal activity
            onProgress?.call(-1);
          }
        },
        options: Options(
          receiveTimeout: const Duration(minutes: 10),
          headers: {
            'User-Agent':
                'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
                    '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
            'Referer': originalUrl,
            'Accept': '*/*',
          },
        ),
      );

      // Save to system gallery
      try {
        await Gal.putVideo(filePath);
      } catch (galleryError) {
        // Log gallery error but don't fail the whole download if it's already on disk
        // Gallery saving error (logging can be added here)
      }

      final file = File(filePath);
      final fileSize = await file.length();

      if (fileSize == 0) {
        await file.delete();
        throw DownloadException(
            'Downloaded file is empty. The link may have expired.');
      }

      // Signal 100% complete
      onProgress?.call(1.0);

      final item = DownloadItem(
        id: id,
        originalUrl: originalUrl,
        platform: platform,
        filePath: filePath,
        thumbnailUrl: thumbnailUrl,
        title: title.isEmpty ? 'Video from $platform' : title,
        downloadedAt: DateTime.now(),
        fileSizeBytes: fileSize,
        quality: quality,
        status: DownloadStatus.completed,
      );

      await _saveToHistory(item);
      return item;
    } on DioException catch (e) {
      final file = File(filePath);
      if (await file.exists()) await file.delete();

      if (e.type == DioExceptionType.cancel) {
        throw DownloadException('Download was cancelled.');
      }
      if (e.type == DioExceptionType.receiveTimeout) {
        throw DownloadException('Download timed out. Check your connection.');
      }
      throw DownloadException(
          'Download failed: ${e.message ?? e.type.name}');
    } catch (e) {
      if (e is DownloadException) rethrow;
      throw DownloadException('Unexpected error: $e');
    }
  }

  // ── History ──────────────────────────────────────────────────────────────

  Future<void> _saveToHistory(DownloadItem item) async {
    final box = await _box;
    await box.put(item.id, item);
  }

  Future<List<DownloadItem>> getHistory() async {
    final box = await _box;
    return box.values.toList().reversed.toList();
  }

  Future<void> deleteItem(DownloadItem item) async {
    if (item.filePath != null) {
      final file = File(item.filePath!);
      if (await file.exists()) await file.delete();
    }
    await item.delete();
  }

  Future<void> clearHistory() async {
    final box = await _box;
    for (final item in box.values) {
      if (item.filePath != null) {
        final file = File(item.filePath!);
        if (await file.exists()) await file.delete();
      }
    }
    await box.clear();
  }

  Future<bool> fileExists(DownloadItem item) async {
    if (item.filePath == null) return false;
    return File(item.filePath!).exists();
  }
}

class DownloadException implements Exception {
  final String message;
  DownloadException(this.message);
  @override
  String toString() => message;
}
