import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models/video_download.dart';
import '../utils/constants.dart';

class VideoDetectorService {
  static final VideoDetectorService _instance = VideoDetectorService._internal();
  factory VideoDetectorService() => _instance;
  VideoDetectorService._internal();

  // Detected videos from current page
  final List<DetectedVideo> _detectedVideos = [];
  
  Function(List<DetectedVideo>)? onVideosDetected;

  List<DetectedVideo> get detectedVideos => List.unmodifiable(_detectedVideos);

  void clearDetected() {
    _detectedVideos.clear();
  }

  /// Called from JavaScript channel when videos are found
  void processJsResult(String jsonData, String pageTitle, String pageUrl) {
    try {
      final List<dynamic> items = json.decode(jsonData);
      final Set<String> seenUrls = {};

      for (final item in items) {
        final url = item['url'] as String? ?? '';
        if (url.isEmpty || seenUrls.contains(url)) continue;
        if (!_isVideoUrl(url)) continue;
        
        seenUrls.add(url);
        final detected = DetectedVideo(
          url: url,
          title: _cleanTitle(pageTitle),
          thumbnailUrl: null,
          qualities: _buildQualityOptions(url),
          sourceSite: _extractDomain(pageUrl),
        );
        
        if (!_detectedVideos.any((v) => v.url == url)) {
          _detectedVideos.add(detected);
        }
      }

      if (_detectedVideos.isNotEmpty) {
        onVideosDetected?.call(_detectedVideos);
      }
    } catch (e) {
      debugPrint('VideoDetector JS parse error: $e');
    }
  }

  /// Check if a network request URL is a video
  bool checkRequestUrl(String url) {
    return _isVideoUrl(url);
  }

  /// Add a video URL detected from network interception
  DetectedVideo? addFromNetworkRequest(String url, String pageTitle, String pageUrl) {
    if (!_isVideoUrl(url)) return null;
    if (_detectedVideos.any((v) => v.url == url)) return null;

    final detected = DetectedVideo(
      url: url,
      title: _cleanTitle(pageTitle),
      thumbnailUrl: null,
      qualities: _buildQualityOptions(url),
      sourceSite: _extractDomain(pageUrl),
    );
    _detectedVideos.add(detected);
    onVideosDetected?.call(_detectedVideos);
    return detected;
  }

  bool _isVideoUrl(String url) {
    final lower = url.toLowerCase();
    // Check extensions
    for (final ext in videoExtensions) {
      if (lower.contains(ext)) return true;
    }
    // Check streaming patterns
    for (final pattern in streamingPatterns) {
      if (lower.contains(pattern)) return true;
    }
    // Check common video CDN patterns
    if (lower.contains('videoplayback') ||
        lower.contains('googlevideo') ||
        lower.contains('/video/') && (lower.contains('token') || lower.contains('sig'))) {
      return true;
    }
    return false;
  }

  List<VideoQualityOption> _buildQualityOptions(String url) {
    final lower = url.toLowerCase();
    
    if (lower.contains('.m3u8') || lower.contains('hls') || lower.contains('manifest')) {
      return [
        VideoQualityOption(
          label: '1080p HD',
          url: url,
          resolution: '1920×1080',
          estimatedSize: '~150 MB',
          isHD: true,
        ),
        VideoQualityOption(
          label: '720p HD',
          url: url,
          resolution: '1280×720',
          estimatedSize: '~80 MB',
          isHD: true,
        ),
        VideoQualityOption(
          label: '480p SD',
          url: url,
          resolution: '854×480',
          estimatedSize: '~45 MB',
        ),
        VideoQualityOption(
          label: '360p SD',
          url: url,
          resolution: '640×360',
          estimatedSize: '~25 MB',
        ),
      ];
    }

    // Direct video file
    return [
      VideoQualityOption(
        label: 'Orijinal Kalite',
        url: url,
        resolution: 'Orijinal',
        estimatedSize: 'Bilinmiyor',
        isHD: true,
      ),
      VideoQualityOption(
        label: '720p HD',
        url: _modifyUrlQuality(url, '720'),
        resolution: '1280×720',
        estimatedSize: '~80 MB',
        isHD: true,
      ),
      VideoQualityOption(
        label: '480p SD',
        url: _modifyUrlQuality(url, '480'),
        resolution: '854×480',
        estimatedSize: '~45 MB',
      ),
    ];
  }

  String _modifyUrlQuality(String url, String quality) {
    // Try to modify quality parameters in URL
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    
    final params = Map<String, String>.from(uri.queryParameters);
    if (params.containsKey('quality')) {
      params['quality'] = quality;
    } else if (params.containsKey('itag')) {
      // YouTube itag mapping
      if (quality == '720') params['itag'] = '22';
      if (quality == '480') params['itag'] = '135';
    }
    
    return uri.replace(queryParameters: params).toString();
  }

  String _cleanTitle(String title) {
    if (title.isEmpty) return 'Video';
    // Remove common suffixes
    String cleaned = title
        .replaceAll(' - YouTube', '')
        .replaceAll(' | Facebook', '')
        .replaceAll(' - Twitter', '')
        .replaceAll(' | Instagram', '');
    
    // Limit length
    if (cleaned.length > 60) {
      cleaned = '${cleaned.substring(0, 57)}...';
    }
    return cleaned.isEmpty ? 'Video' : cleaned;
  }

  String _extractDomain(String url) {
    try {
      final uri = Uri.parse(url);
      String host = uri.host;
      if (host.startsWith('www.')) host = host.substring(4);
      return host;
    } catch (_) {
      return 'Bilinmeyen';
    }
  }
}
