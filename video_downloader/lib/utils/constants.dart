import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0A0A0F);
  static const surface = Color(0xFF13131A);
  static const surfaceLight = Color(0xFF1C1C28);
  static const accent = Color(0xFF6C63FF);
  static const accentLight = Color(0xFF9D97FF);
  static const accentGlow = Color(0x336C63FF);
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF9CA3AF);
  static const textMuted = Color(0xFF4B5563);
  static const cardBorder = Color(0xFF1F1F2E);
  static const shimmerBase = Color(0xFF1C1C28);
  static const shimmerHighlight = Color(0xFF2A2A3A);
}

class AppStrings {
  static const appName = 'All Video Downloader';
  static const browserTab = 'Tarayıcı';
  static const downloadsTab = 'İndirilenler';
  static const enterUrl = 'URL girin veya arama yapın...';
  static const videoDetected = 'Video tespit edildi!';
  static const download = 'İndir';
  static const cancel = 'İptal';
  static const selectQuality = 'Kalite Seçin';
  static const noDownloads = 'Henüz indirilen video yok';
  static const startBrowsing = 'Tarayıcıdan video bulun ve indirin';
  static const permissionDenied = 'Depolama izni gerekli';
  static const downloadStarted = 'İndirme başladı';
  static const downloadComplete = 'İndirme tamamlandı';
  static const downloadFailed = 'İndirme başarısız';
  static const delete = 'Sil';
  static const share = 'Paylaş';
  static const open = 'Aç';
}

class VideoQuality {
  final String label;
  final String resolution;
  final String fileSize;
  final String url;
  final bool isHD;

  const VideoQuality({
    required this.label,
    required this.resolution,
    required this.fileSize,
    required this.url,
    this.isHD = false,
  });
}

// Common video URL patterns to detect
const List<String> videoExtensions = [
  '.mp4', '.mkv', '.webm', '.mov', '.avi',
  '.m4v', '.flv', '.wmv', '.3gp', '.ts',
];

const List<String> videoMimeTypes = [
  'video/mp4', 'video/webm', 'video/ogg',
  'video/x-matroska', 'application/x-mpegURL',
  'application/vnd.apple.mpegurl',
];

const List<String> streamingPatterns = [
  '.m3u8', '.mpd', 'manifest', 'playlist',
  'video/segment', 'chunk-',
];

const String defaultHomePage = 'https://www.google.com';

// JavaScript to inject for video detection
const String videoDetectorJS = '''
(function() {
  function findVideos() {
    var videos = [];
    
    // Check video elements
    var videoElements = document.querySelectorAll('video');
    videoElements.forEach(function(v) {
      if (v.src && v.src.length > 0) {
        videos.push({url: v.src, type: 'element'});
      }
      var sources = v.querySelectorAll('source');
      sources.forEach(function(s) {
        if (s.src) videos.push({url: s.src, type: 'source'});
      });
    });
    
    // Check for common video player configs
    var scripts = document.querySelectorAll('script');
    scripts.forEach(function(s) {
      var text = s.textContent || '';
      var matches = text.match(/(https?:[^"'\\s]+\\.mp4[^"'\\s]*)/g);
      if (matches) {
        matches.forEach(function(m) { videos.push({url: m, type: 'script'}); });
      }
      var m3u8 = text.match(/(https?:[^"'\\s]+\\.m3u8[^"'\\s]*)/g);
      if (m3u8) {
        m3u8.forEach(function(m) { videos.push({url: m, type: 'hls'}); });
      }
    });
    
    return videos;
  }
  
  var found = findVideos();
  if (found.length > 0) {
    VideoChannel.onVideosFound(JSON.stringify(found));
  }
  
  // Monitor for dynamically loaded videos
  var observer = new MutationObserver(function(mutations) {
    var newVideos = findVideos();
    if (newVideos.length > 0) {
      VideoChannel.onVideosFound(JSON.stringify(newVideos));
    }
  });
  observer.observe(document.body, {childList: true, subtree: true, attributes: true});
})();
''';
