import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

import '../services/download_service.dart';
import '../models/video_download.dart';
import '../utils/constants.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Consumer<DownloadService>(
                builder: (_, service, __) {
                  if (service.downloads.isEmpty) {
                    return _buildEmptyState();
                  }
                  return _buildDownloadsList(context, service);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Consumer<DownloadService>(builder: (_, service, __) {
      return Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        color: AppColors.surface,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.downloadsTab,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  '${service.totalDownloads} video • ${service.runningDownloads} aktif',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (service.runningDownloads > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.accentGlow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 12, height: 12,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${service.runningDownloads} aktif',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(
              Icons.download_for_offline_outlined,
              size: 48,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            AppStrings.noDownloads,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            AppStrings.startBrowsing,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildDownloadsList(BuildContext context, DownloadService service) {
    final active = service.activeDownloads;
    final completed = service.completedDownloads;
    final others = service.downloads
        .where((d) => d.status != DownloadStatus.running && 
                       d.status != DownloadStatus.pending &&
                       d.status != DownloadStatus.complete)
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        if (active.isNotEmpty) ...[
          _SectionHeader(title: 'İndiriliyor', count: active.length),
          ...active.map((d) => _DownloadCard(download: d, isActive: true)),
        ],
        if (completed.isNotEmpty) ...[
          _SectionHeader(title: 'Tamamlandı', count: completed.length),
          ...completed.map((d) => _DownloadCard(download: d, isActive: false)),
        ],
        if (others.isNotEmpty) ...[
          _SectionHeader(title: 'Diğer', count: others.length),
          ...others.map((d) => _DownloadCard(download: d, isActive: false)),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadCard extends StatelessWidget {
  final VideoDownload download;
  final bool isActive;

  const _DownloadCard({required this.download, required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? AppColors.accent.withOpacity(0.3) : AppColors.cardBorder,
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Thumbnail / Icon
                Container(
                  width: 60, height: 60,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: download.thumbnailPath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(download.thumbnailPath!),
                            fit: BoxFit.cover,
                          ),
                        )
                      : const Icon(
                          Icons.play_circle_filled_rounded,
                          color: AppColors.accent,
                          size: 32,
                        ),
                ),
                const SizedBox(width: 12),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        download.title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          _Chip(
                            label: download.quality,
                            color: download.quality.contains('1080') || download.quality.contains('720')
                                ? AppColors.accent
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          _Chip(label: download.fileSize, color: AppColors.textMuted),
                          const SizedBox(width: 6),
                          _Chip(label: download.sourceSite, color: AppColors.textMuted),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('d MMM yyyy, HH:mm').format(download.createdAt),
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                // Status / Actions
                _StatusIcon(status: download.status),
              ],
            ),
          ),
          // Progress bar for active downloads
          if (isActive) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: download.progress / 100,
                      backgroundColor: AppColors.surfaceLight,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '%${download.progress} tamamlandı',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      Row(
                        children: [
                          _ActionBtn(
                            icon: download.status == DownloadStatus.paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            onTap: () {
                              final service = context.read<DownloadService>();
                              if (download.status == DownloadStatus.paused) {
                                service.resumeDownload(download.id);
                              } else {
                                service.pauseDownload(download.id);
                              }
                            },
                          ),
                          _ActionBtn(
                            icon: Icons.stop_rounded,
                            color: AppColors.error,
                            onTap: () => context.read<DownloadService>().cancelDownload(download.id),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          // Action buttons for completed
          if (download.status == DownloadStatus.complete)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: _BigActionBtn(
                      icon: Icons.play_arrow_rounded,
                      label: AppStrings.open,
                      onTap: () => OpenFile.open(download.filePath),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BigActionBtn(
                      icon: Icons.share_rounded,
                      label: AppStrings.share,
                      onTap: () => Share.shareXFiles([XFile(download.filePath)]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _BigActionBtn(
                      icon: Icons.delete_outline_rounded,
                      label: AppStrings.delete,
                      color: AppColors.error,
                      onTap: () => _confirmDelete(context),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Videoyu Sil'),
        content: Text('${download.title}\n\nBu video silinecek. Emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('İptal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () {
              Navigator.pop(context);
              context.read<DownloadService>().deleteDownload(download.id);
            },
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;

  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final DownloadStatus status;

  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case DownloadStatus.complete:
        return const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 24);
      case DownloadStatus.failed:
        return const Icon(Icons.error_rounded, color: AppColors.error, size: 24);
      case DownloadStatus.canceled:
        return const Icon(Icons.cancel_rounded, color: AppColors.textMuted, size: 24);
      case DownloadStatus.running:
        return const SizedBox(
          width: 24, height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.accent),
        );
      default:
        return const Icon(Icons.hourglass_empty_rounded, color: AppColors.textMuted, size: 24);
    }
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color color;

  const _ActionBtn({required this.icon, required this.onTap, this.color = AppColors.textSecondary});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 20, color: color),
      onPressed: onTap,
      padding: const EdgeInsets.all(4),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
    );
  }
}

class _BigActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _BigActionBtn({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = AppColors.accent,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
