import 'package:hive/hive.dart';

part 'download_item.g.dart';

@HiveType(typeId: 0)
class DownloadItem extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String originalUrl;

  @HiveField(2)
  final String platform;

  @HiveField(3)
  final String? filePath;

  @HiveField(4)
  final String? thumbnailUrl;

  @HiveField(5)
  final String title;

  @HiveField(6)
  final DateTime downloadedAt;

  @HiveField(7)
  final int fileSizeBytes;

  @HiveField(8)
  final String quality;

  @HiveField(9)
  final DownloadStatus status;

  DownloadItem({
    required this.id,
    required this.originalUrl,
    required this.platform,
    this.filePath,
    this.thumbnailUrl,
    required this.title,
    required this.downloadedAt,
    this.fileSizeBytes = 0,
    this.quality = 'HD',
    this.status = DownloadStatus.completed,
  });

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String get platformIcon {
    switch (platform.toLowerCase()) {
      case 'tiktok': return '🎵';
      case 'instagram': return '📸';
      case 'facebook': return '👥';
      case 'twitter': return '🐦';
      case 'vimeo': return '🎬';
      default: return '📹';
    }
  }
}

@HiveType(typeId: 1)
enum DownloadStatus {
  @HiveField(0)
  downloading,
  @HiveField(1)
  completed,
  @HiveField(2)
  failed,
}

