import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:provider/provider.dart';

import '../utils/constants.dart';
import '../services/video_detector_service.dart';
import '../services/download_service.dart';
import '../models/video_download.dart';
import '../widgets/video_detected_banner.dart';
import '../widgets/quality_picker_dialog.dart';

class BrowserScreen extends StatefulWidget {
  const BrowserScreen({super.key});

  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  late final WebViewController _webViewController;
  late final VideoDetectorService _detector;
  final TextEditingController _urlController = TextEditingController();

  String _currentUrl = defaultHomePage;
  String _pageTitle = '';
  bool _isLoading = false;
  bool _canGoBack = false;
  bool _canGoForward = false;
  double _loadingProgress = 0;
  bool _showUrlBar = false;
  List<DetectedVideo> _detectedVideos = [];

  @override
  void initState() {
    super.initState();
    _detector = VideoDetectorService();
    _detector.onVideosDetected = (videos) {
      if (mounted) {
        setState(() => _detectedVideos = videos);
      }
    };
    _initWebView();
  }

  void _initWebView() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
          'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36')
      ..setBackgroundColor(AppColors.background)
      ..addJavaScriptChannel(
        'VideoChannel',
        onMessageReceived: (message) {
          _detector.processJsResult(message.message, _pageTitle, _currentUrl);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            setState(() {
              _isLoading = true;
              _loadingProgress = 0;
              _currentUrl = url;
              _detectedVideos = [];
              _detector.clearDetected();
            });
            _urlController.text = url;
            _updateNavState();
          },
          onProgress: (progress) {
            setState(() => _loadingProgress = progress / 100);
          },
          onPageFinished: (url) async {
            setState(() {
              _isLoading = false;
              _currentUrl = url;
            });
            _urlController.text = url;
            _updateNavState();

            // Get page title
            final title = await _webViewController.getTitle();
            setState(() => _pageTitle = title ?? '');

            // Inject video detector
            await _webViewController.runJavaScript(videoDetectorJS);
          },
          onWebResourceError: (error) {
            setState(() => _isLoading = false);
          },
          onNavigationRequest: (request) {
            // Check if it's a video URL
            if (_detector.checkRequestUrl(request.url)) {
              _detector.addFromNetworkRequest(request.url, _pageTitle, _currentUrl);
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(defaultHomePage));
  }

  Future<void> _updateNavState() async {
    final canBack = await _webViewController.canGoBack();
    final canForward = await _webViewController.canGoForward();
    if (mounted) {
      setState(() {
        _canGoBack = canBack;
        _canGoForward = canForward;
      });
    }
  }

  void _navigateTo(String input) {
    String url = input.trim();
    if (url.isEmpty) return;

    // Detect if it's a search or URL
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      if (url.contains('.') && !url.contains(' ')) {
        url = 'https://$url';
      } else {
        url = 'https://www.google.com/search?q=${Uri.encodeComponent(url)}';
      }
    }

    _webViewController.loadRequest(Uri.parse(url));
    setState(() => _showUrlBar = false);
    FocusScope.of(context).unfocus();
  }

  void _showQualityPicker(DetectedVideo video) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QualityPickerDialog(
        video: video,
        onQualitySelected: (quality) {
          _startDownload(video, quality);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _startDownload(DetectedVideo video, VideoQualityOption quality) async {
    final service = context.read<DownloadService>();
    try {
      await service.startDownload(
        url: quality.url,
        title: video.title,
        quality: quality.label,
        estimatedSize: quality.estimatedSize,
        sourceSite: video.sourceSite,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${AppStrings.downloadStarted}: ${video.title}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            if (_isLoading)
              LinearProgressIndicator(
                value: _loadingProgress,
                backgroundColor: AppColors.surfaceLight,
                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                minHeight: 2,
              ),
            // Video detected banner
            if (_detectedVideos.isNotEmpty)
              VideoDetectedBanner(
                count: _detectedVideos.length,
                onTap: () => _showQualityPicker(_detectedVideos.last),
                onViewAll: _detectedVideos.length > 1
                    ? () => _showAllVideosSheet()
                    : null,
              ),
            Expanded(
              child: WebViewWidget(controller: _webViewController),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      height: 56,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          // Back
          _NavButton(
            icon: Icons.arrow_back_ios_rounded,
            enabled: _canGoBack,
            onTap: () => _webViewController.goBack(),
          ),
          // Forward
          _NavButton(
            icon: Icons.arrow_forward_ios_rounded,
            enabled: _canGoForward,
            onTap: () => _webViewController.goForward(),
          ),
          // URL Bar
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _showUrlBar = true),
              child: _showUrlBar
                  ? TextField(
                      controller: _urlController,
                      autofocus: true,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: AppStrings.enterUrl,
                        hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                        filled: true,
                        fillColor: AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary, size: 18),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.close, size: 16),
                          color: AppColors.textSecondary,
                          onPressed: () => setState(() => _showUrlBar = false),
                        ),
                      ),
                      onSubmitted: _navigateTo,
                      textInputAction: TextInputAction.go,
                    )
                  : Container(
                      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _currentUrl.startsWith('https') ? Icons.lock_rounded : Icons.public_rounded,
                            size: 14,
                            color: _currentUrl.startsWith('https') ? AppColors.success : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              _pageTitle.isNotEmpty ? _pageTitle : _currentUrl,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
          // Refresh / Stop
          _NavButton(
            icon: _isLoading ? Icons.close_rounded : Icons.refresh_rounded,
            enabled: true,
            onTap: () {
              if (_isLoading) {
                _webViewController.loadRequest(Uri.parse('about:blank'));
              } else {
                _webViewController.reload();
              }
            },
          ),
        ],
      ),
    );
  }

  void _showAllVideosSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: AppColors.textMuted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Icon(Icons.video_library_rounded, color: AppColors.accent),
                  const SizedBox(width: 8),
                  Text(
                    '${_detectedVideos.length} Video Bulundu',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(_detectedVideos.length, (i) {
              final video = _detectedVideos[i];
              return ListTile(
                leading: Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.accentGlow,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.play_circle_filled_rounded, color: AppColors.accent),
                ),
                title: Text(video.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(video.sourceSite, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                trailing: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    _showQualityPicker(video);
                  },
                  child: const Text('İndir', style: TextStyle(fontSize: 13)),
                ),
              );
            }),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  const _NavButton({required this.icon, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20),
      color: enabled ? Colors.white : AppColors.textMuted,
      onPressed: enabled ? onTap : null,
    );
  }
}
