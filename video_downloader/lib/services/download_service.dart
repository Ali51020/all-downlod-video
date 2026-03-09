import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_downloader/flutter_downloader.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/video_download.dart';

class DownloadService extends ChangeNotifier {
  final List<VideoDownload> _downloads = [];
  bool _initialized = false;

  List<VideoDownload> get downloads => List.unmodifiable(_downloads);
  List<VideoDownload> get activeDownloads =>
      _downloads.where((d) => d.status == DownloadStatus.running || d.status == DownloadStatus.pending).toList();
  List<VideoDownload> get completedDownloads =>
      _downloads.where((d) => d.status == DownloadStatus.complete).toList();

  DownloadService() {
    _init();
  }

  Future<void> _init() async {
    if (_initialized) return;
    _initialized = true;
    await _loadDownloads();
    FlutterDownloader.registerCallback(_downloadCallback);
  }

  @pragma('vm:entry-point')
  static void _downloadCallback(String id, int status, int progress) {
    // This is called in isolate; update via port in production
    debugPrint('Download $id: status=$status progress=$progress');
  }

  Future<bool> requestPermissions() async {
    if (Platform.isAndroid) {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        final manageStatus = await Permission.manageExternalStorage.request();
        return manageStatus.isGranted;
      }
      return status.isGranted;
    }
    return true;
  }

  Future<String> _getDownloadDir() async {
    if (Platform.isAndroid) {
      // Try to use public Downloads folder
      final dir = Directory('/storage/emulated/0/Download/VideoDownloader');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir.path;
    }
    final dir = await getApplicationDocumentsDirectory();
    final videoDir = Directory('${dir.path}/VideoDownloader');
    if (!await videoDir.exists()) {
      await videoDir.create(recursive: true);
    }
    return videoDir.path;
  }

  Future<void> startDownload({
    required String url,
    required String title,
    required String quality,
    required String estimatedSize,
    required String sourceSite,
  }) async {
    final hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception('Depolama izni gerekli');
    }

    final dir = await _getDownloadDir();
    final fileName = _sanitizeFileName('${title}_$quality.mp4');
    
    final taskId = await FlutterDownloader.enqueue(
      url: url,
      savedDir: dir,
      fileName: fileName,
      showNotification: true,
      openFileFromNotification: true,
      headers: {
        'User-Agent': 'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36',
        'Referer': 'https://$sourceSite',
      },
    );

    if (taskId != null) {
      final download = VideoDownload(
        id: taskId,
        title: title,
        url: url,
        filePath: '$dir/$fileName',
        quality: quality,
        fileSize: estimatedSize,
        status: DownloadStatus.pending,
        progress: 0,
        createdAt: DateTime.now(),
        sourceSite: sourceSite,
      );
      _downloads.insert(0, download);
      await _saveDownloads();
      notifyListeners();
    }
  }

  Future<void> pauseDownload(String id) async {
    await FlutterDownloader.pause(taskId: id);
    _updateStatus(id, DownloadStatus.paused);
  }

  Future<void> resumeDownload(String id) async {
    final newTaskId = await FlutterDownloader.resume(taskId: id);
    if (newTaskId != null) {
      _updateId(id, newTaskId);
      _updateStatus(newTaskId, DownloadStatus.running);
    }
  }

  Future<void> cancelDownload(String id) async {
    await FlutterDownloader.cancel(taskId: id);
    _updateStatus(id, DownloadStatus.canceled);
  }

  Future<void> deleteDownload(String id) async {
    final download = _downloads.firstWhere((d) => d.id == id, orElse: () => throw Exception('Not found'));
    
    // Delete file
    final file = File(download.filePath);
    if (await file.exists()) {
      await file.delete();
    }
    
    await FlutterDownloader.remove(taskId: id, shouldDeleteContent: false);
    _downloads.removeWhere((d) => d.id == id);
    await _saveDownloads();
    notifyListeners();
  }

  void updateProgress(String id, int progress, DownloadStatus status) {
    final index = _downloads.indexWhere((d) => d.id == id);
    if (index != -1) {
      _downloads[index] = _downloads[index].copyWith(
        progress: progress,
        status: status,
      );
      notifyListeners();
    }
  }

  void _updateStatus(String id, DownloadStatus status) {
    final index = _downloads.indexWhere((d) => d.id == id);
    if (index != -1) {
      _downloads[index] = _downloads[index].copyWith(status: status);
      notifyListeners();
    }
  }

  void _updateId(String oldId, String newId) {
    final index = _downloads.indexWhere((d) => d.id == oldId);
    if (index != -1) {
      _downloads[index] = _downloads[index].copyWith(id: newId);
      notifyListeners();
    }
  }

  Future<void> _saveDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    final list = _downloads.map((d) => json.encode(d.toMap())).toList();
    await prefs.setStringList('downloads', list);
  }

  Future<void> _loadDownloads() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('downloads') ?? [];
    _downloads.clear();
    for (final item in list) {
      try {
        _downloads.add(VideoDownload.fromMap(json.decode(item)));
      } catch (_) {}
    }
    notifyListeners();
  }

  String _sanitizeFileName(String name) {
    return name
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .toLowerCase();
  }

  int get totalDownloads => _downloads.length;
  int get runningDownloads => _downloads.where((d) => d.status == DownloadStatus.running).length;
}
