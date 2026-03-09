enum DownloadStatus { pending, running, paused, complete, failed, canceled }

class VideoDownload {
  final String id;
  final String title;
  final String url;
  final String filePath;
  final String? thumbnailPath;
  final String quality;
  final String fileSize;
  final DownloadStatus status;
  final int progress; // 0-100
  final DateTime createdAt;
  final String sourceSite;

  const VideoDownload({
    required this.id,
    required this.title,
    required this.url,
    required this.filePath,
    this.thumbnailPath,
    required this.quality,
    required this.fileSize,
    required this.status,
    required this.progress,
    required this.createdAt,
    required this.sourceSite,
  });

  VideoDownload copyWith({
    String? id,
    String? title,
    String? url,
    String? filePath,
    String? thumbnailPath,
    String? quality,
    String? fileSize,
    DownloadStatus? status,
    int? progress,
    DateTime? createdAt,
    String? sourceSite,
  }) {
    return VideoDownload(
      id: id ?? this.id,
      title: title ?? this.title,
      url: url ?? this.url,
      filePath: filePath ?? this.filePath,
      thumbnailPath: thumbnailPath ?? this.thumbnailPath,
      quality: quality ?? this.quality,
      fileSize: fileSize ?? this.fileSize,
      status: status ?? this.status,
      progress: progress ?? this.progress,
      createdAt: createdAt ?? this.createdAt,
      sourceSite: sourceSite ?? this.sourceSite,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'url': url,
      'filePath': filePath,
      'thumbnailPath': thumbnailPath,
      'quality': quality,
      'fileSize': fileSize,
      'status': status.index,
      'progress': progress,
      'createdAt': createdAt.toIso8601String(),
      'sourceSite': sourceSite,
    };
  }

  factory VideoDownload.fromMap(Map<String, dynamic> map) {
    return VideoDownload(
      id: map['id'],
      title: map['title'],
      url: map['url'],
      filePath: map['filePath'],
      thumbnailPath: map['thumbnailPath'],
      quality: map['quality'],
      fileSize: map['fileSize'],
      status: DownloadStatus.values[map['status']],
      progress: map['progress'],
      createdAt: DateTime.parse(map['createdAt']),
      sourceSite: map['sourceSite'] ?? '',
    );
  }
}

class DetectedVideo {
  final String url;
  final String title;
  final String? thumbnailUrl;
  final List<VideoQualityOption> qualities;
  final String sourceSite;

  const DetectedVideo({
    required this.url,
    required this.title,
    this.thumbnailUrl,
    required this.qualities,
    required this.sourceSite,
  });
}

class VideoQualityOption {
  final String label;
  final String url;
  final String resolution;
  final String estimatedSize;
  final bool isHD;

  const VideoQualityOption({
    required this.label,
    required this.url,
    required this.resolution,
    required this.estimatedSize,
    this.isHD = false,
  });
}
