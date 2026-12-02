import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_icon_button.dart';
import '../../core/widgets/app_surface.dart';
import '../../core/widgets/notice_banner.dart';
import '../../core/widgets/page_title.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/status_chip.dart';
import '../../data/settings.dart';
import 'detection.dart';
import 'vision_controller.dart';
import 'widgets/detection_overlay.dart';
import 'widgets/mjpeg_frame_view.dart';

class VisionScreen extends StatefulWidget {
  const VisionScreen({
    super.key,
    required this.settings,
    required this.active,
    required this.onOpenSettings,
  });

  final AppSettings settings;
  final bool active;
  final VoidCallback onOpenSettings;

  @override
  State<VisionScreen> createState() => _VisionScreenState();
}

class _VisionScreenState extends State<VisionScreen> {
  late final VisionController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VisionController(settings: widget.settings);
    if (widget.active) {
      unawaited(_controller.setActive(true));
    }
  }

  @override
  void didUpdateWidget(VisionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.settings.normalizedVisionStreamUrl !=
            oldWidget.settings.normalizedVisionStreamUrl ||
        widget.settings.normalizedVisionSocketUrl !=
            oldWidget.settings.normalizedVisionSocketUrl) {
      _controller.updateSettings(widget.settings);
    }
    if (widget.active != oldWidget.active) {
      unawaited(_controller.setActive(widget.active));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final hasStream = _controller.hasStream;
        final pestCount = _controller.detections
            .where((item) => item.isPest)
            .length;
        return RefreshIndicator(
          color: AppColors.leaf,
          backgroundColor: AppColors.card,
          onRefresh: _controller.retry,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              PageTitle(
                eyebrow: 'Vision Hub',
                title: 'Kamera & deteksi',
                subtitle: hasStream
                    ? _endpointLabel(_controller.settings.visionStreamUrl)
                    : 'Stream dan metadata belum diatur',
                trailing: _statusChip(
                  hasStream ? _controller.streamStatus : VisionLinkStatus.idle,
                  configured: hasStream,
                  idleLabel: hasStream ? 'Nonaktif' : 'Belum diatur',
                ),
              ),
              const SizedBox(height: 16),
              if (!hasStream)
                _SetupView(onOpenSettings: widget.onOpenSettings)
              else ...[
                _CameraViewport(controller: _controller),
                const SizedBox(height: 12),
                _ConnectionCard(
                  controller: _controller,
                  onOpenSettings: widget.onOpenSettings,
                ),
                if (pestCount > 0) ...[
                  const SizedBox(height: 12),
                  NoticeBanner(
                    title: 'Hama terdeteksi',
                    message:
                        'Metadata server menandai $pestCount objek sebagai hama. Periksa tanaman pada area kamera.',
                    tone: NoticeTone.error,
                  ),
                ],
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'Deteksi terakhir',
                  caption: _controller.hasMetadata
                      ? (_controller.lastMetadataAt == null
                            ? 'Menunggu metadata dari server'
                            : 'Diperbarui ${Fmt.relative(_controller.lastMetadataAt)}')
                      : 'WebSocket metadata belum diatur',
                ),
                const SizedBox(height: 10),
                _DetectionsCard(
                  controller: _controller,
                  onOpenSettings: widget.onOpenSettings,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

StatusChip _statusChip(
  VisionLinkStatus status, {
  required bool configured,
  String idleLabel = 'Nonaktif',
}) {
  if (!configured) {
    return const StatusChip(
      label: 'Belum diatur',
      tone: ChipTone.neutral,
      icon: Icons.videocam_off_outlined,
    );
  }
  return switch (status) {
    VisionLinkStatus.live => const StatusChip(
      label: 'LIVE',
      tone: ChipTone.success,
      icon: Icons.fiber_manual_record,
    ),
    VisionLinkStatus.connecting => const StatusChip(
      label: 'Menyambung',
      tone: ChipTone.warning,
    ),
    VisionLinkStatus.error => const StatusChip(
      label: 'Terputus',
      tone: ChipTone.danger,
    ),
    VisionLinkStatus.idle => StatusChip(
      label: idleLabel,
      tone: ChipTone.neutral,
    ),
  };
}

String _endpointLabel(String raw) {
  final uri = Uri.tryParse(raw.trim());
  if (uri == null || uri.host.isEmpty) return raw;
  final authority = uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  final path = uri.path;
  return path.isEmpty || path == '/'
      ? authority
      : '$authority${path.length > 44 ? '${path.substring(0, 44)}…' : path}';
}

class _CameraViewport extends StatelessWidget {
  const _CameraViewport({required this.controller});

  final VisionController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.streamStatus;
    return Semantics(
      label:
          'Tampilan stream kamera, status ${_statusChip(status, configured: true).label}, ${controller.detections.length} objek terdeteksi',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: ColoredBox(
            color: AppColors.ink,
            child: Stack(
              fit: StackFit.expand,
              children: [
                MjpegFrameView(frames: controller.frame),
                ValueListenableBuilder<Size?>(
                  valueListenable: controller.frameSize,
                  builder: (context, frameSize, _) {
                    return DetectionOverlay(
                      detections: controller.detections,
                      frameSize: frameSize,
                    );
                  },
                ),
                if (status != VisionLinkStatus.error)
                  ValueListenableBuilder<Uint8List?>(
                    valueListenable: controller.frame,
                    builder: (context, bytes, _) {
                      if (bytes != null) return const SizedBox.shrink();
                      return _WaitingOverlay(status: status);
                    },
                  ),
                if (status == VisionLinkStatus.error)
                  _StreamErrorOverlay(
                    message:
                        controller.streamError ??
                        'Stream kamera terputus dari server.',
                    onRetry: controller.retry,
                  ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: _statusChip(status, configured: true),
                ),
                if (status == VisionLinkStatus.live)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: _FpsBadge(fps: controller.fps),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FpsBadge extends StatelessWidget {
  const _FpsBadge({required this.fps});

  final ValueNotifier<int> fps;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: fps,
      builder: (context, value, _) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            '$value FPS',
            style: AppType.numeric(
              10,
              weight: 600,
              color: Colors.white,
              height: 1.2,
            ),
          ),
        );
      },
    );
  }
}

class _WaitingOverlay extends StatelessWidget {
  const _WaitingOverlay({required this.status});

  final VisionLinkStatus status;

  @override
  Widget build(BuildContext context) {
    final message = switch (status) {
      VisionLinkStatus.connecting => 'Menghubungkan ke kamera…',
      VisionLinkStatus.live => 'Stream terhubung. Menunggu frame pertama…',
      VisionLinkStatus.idle => 'Stream belum aktif.',
      VisionLinkStatus.error => 'Stream terputus.',
    };
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.55),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.leafLight.withValues(alpha: 0.9),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppType.inter(
                  11.5,
                  color: Colors.white.withValues(alpha: 0.85),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StreamErrorOverlay extends StatelessWidget {
  const _StreamErrorOverlay({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.8),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.videocam_off_outlined,
                size: 24,
                color: Colors.white.withValues(alpha: 0.82),
              ),
              const SizedBox(height: 7),
              Text(
                message,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  11,
                  color: Colors.white.withValues(alpha: 0.82),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: () => unawaited(onRetry()),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(96, 40),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConnectionCard extends StatelessWidget {
  const _ConnectionCard({
    required this.controller,
    required this.onOpenSettings,
  });

  final VisionController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final hasError =
        controller.streamError != null || controller.detectionError != null;
    return AppSurface(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Koneksi server',
            style: AppType.inter(14, weight: 650, color: AppColors.ink),
          ),
          const SizedBox(height: 11),
          _LinkRow(
            title: 'Stream MJPEG',
            detail: _endpointLabel(
              controller.settings.normalizedVisionStreamUrl,
            ),
            status: _statusChip(controller.streamStatus, configured: true),
            error: controller.streamError,
          ),
          const Divider(height: 19, color: AppColors.line),
          _LinkRow(
            title: 'Metadata deteksi',
            detail: controller.hasMetadata
                ? _endpointLabel(controller.settings.normalizedVisionSocketUrl)
                : 'Tambahkan URL WebSocket untuk kotak deteksi.',
            status: controller.hasMetadata
                ? _statusChip(controller.detectionStatus, configured: true)
                : const StatusChip(
                    label: 'Opsional',
                    tone: ChipTone.neutral,
                    dense: true,
                  ),
            error: controller.detectionError,
          ),
          if (!controller.hasMetadata) ...[
            const SizedBox(height: 8),
            Text(
              'Tanpa metadata, video tetap tampil tanpa kotak dan label deteksi.',
              style: AppType.inter(10.5, color: AppColors.mute, height: 1.4),
            ),
          ],
          if (hasError) ...[
            const SizedBox(height: 11),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => unawaited(controller.retry()),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Hubungkan ulang'),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(Icons.tune_rounded, size: 15),
              label: const Text('Ubah URL kamera'),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.title,
    required this.detail,
    required this.status,
    this.error,
  });

  final String title;
  final String detail;
  final Widget status;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppType.inter(
                  12.5,
                  weight: 600,
                  color: AppColors.ink,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(10.5, color: AppColors.mute, height: 1.3),
              ),
              if (error != null) ...[
                const SizedBox(height: 4),
                Text(
                  error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    10.5,
                    color: AppColors.danger,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Padding(padding: const EdgeInsets.only(top: 1), child: status),
      ],
    );
  }
}

class _DetectionsCard extends StatelessWidget {
  const _DetectionsCard({
    required this.controller,
    required this.onOpenSettings,
  });

  final VisionController controller;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final detections = controller.detections;
    final sorted = [...detections]
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    final visible = sorted.take(8).toList(growable: false);
    final remaining = sorted.length - visible.length;

    return AppSurface(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!controller.hasMetadata)
            _MetadataMissing(onOpenSettings: onOpenSettings)
          else if (controller.detectionStatus == VisionLinkStatus.error)
            _MetadataError(
              message:
                  controller.detectionError ??
                  'Koneksi metadata terputus dari server.',
            )
          else if (detections.isEmpty)
            _NoDetections(
              waiting: controller.lastMetadataAt == null,
              connecting:
                  controller.detectionStatus == VisionLinkStatus.connecting,
            )
          else
            Column(
              children: [
                for (var index = 0; index < visible.length; index++) ...[
                  _DetectionRow(detection: visible[index]),
                  if (index != visible.length - 1)
                    const Divider(height: 17, color: AppColors.line),
                ],
              ],
            ),
          if (remaining > 0) ...[
            const SizedBox(height: 9),
            Text(
              '+$remaining objek lain tetap digambar pada video.',
              style: AppType.inter(10, color: AppColors.mute),
            ),
          ],
          if (controller.hasMetadata) ...[
            const SizedBox(height: 11),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 13,
                  color: AppColors.mute,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kotak dan label berasal dari metadata server. Aplikasi tidak menjalankan model deteksi sendiri.',
                    style: AppType.inter(
                      9.5,
                      color: AppColors.mute,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetectionRow extends StatelessWidget {
  const _DetectionRow({required this.detection});

  final Detection detection;

  @override
  Widget build(BuildContext context) {
    final pest = detection.isPest;
    return Row(
      children: [
        AppIconTile(
          icon: pest ? Icons.bug_report_outlined : Icons.crop_free_rounded,
          size: 26,
          color: pest ? AppColors.danger : AppColors.leafDark,
          background: pest ? AppColors.dangerSoft : AppColors.leafLight,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                detection.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  12.5,
                  weight: 600,
                  color: AppColors.ink,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                pest ? 'Ditandai sebagai hama' : 'Objek terdeteksi',
                style: AppType.inter(10, color: AppColors.mute, height: 1.25),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          detection.confidence.toStringAsFixed(2),
          style: AppType.numeric(
            12,
            weight: 600,
            color: AppColors.ink,
            height: 1.2,
          ),
        ),
        const SizedBox(width: 7),
        StatusChip(
          label: pest ? 'Hama' : 'Objek',
          tone: pest ? ChipTone.danger : ChipTone.neutral,
          dense: true,
        ),
      ],
    );
  }
}

class _MetadataMissing extends StatelessWidget {
  const _MetadataMissing({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppIconTile(
          icon: Icons.hub_outlined,
          size: 28,
          color: AppColors.info,
          background: AppColors.infoSoft,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Metadata belum diatur',
                style: AppType.inter(12.5, weight: 600, color: AppColors.ink),
              ),
              const SizedBox(height: 3),
              Text(
                'Video dapat diputar tanpa metadata. Tambahkan URL WebSocket untuk menerima kotak dan label deteksi.',
                style: AppType.inter(10.5, color: AppColors.mute, height: 1.45),
              ),
              const SizedBox(height: 4),
              PressScale(
                onTap: onOpenSettings,
                haptic: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    'Atur URL metadata',
                    style: AppType.inter(
                      11.5,
                      weight: 650,
                      color: AppColors.leaf,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MetadataError extends StatelessWidget {
  const _MetadataError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.link_off_rounded, size: 18, color: AppColors.danger),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: AppType.inter(11.5, color: AppColors.danger, height: 1.45),
          ),
        ),
      ],
    );
  }
}

class _NoDetections extends StatelessWidget {
  const _NoDetections({required this.waiting, required this.connecting});

  final bool waiting;
  final bool connecting;

  @override
  Widget build(BuildContext context) {
    final title = waiting
        ? (connecting ? 'Menunggu metadata' : 'Belum ada pesan metadata')
        : 'Tidak ada objek terdeteksi';
    final message = waiting
        ? 'Kotak deteksi akan muncul setelah server mengirim pesan WebSocket.'
        : 'Server tidak menandai objek pada pesan terakhir.';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIconTile(
          icon: waiting
              ? Icons.hourglass_empty_rounded
              : Icons.search_off_rounded,
          size: 28,
          color: AppColors.leafDark,
          background: AppColors.leafLight,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppType.inter(12.5, weight: 600, color: AppColors.ink),
              ),
              const SizedBox(height: 3),
              Text(
                message,
                style: AppType.inter(10.5, color: AppColors.mute, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SetupView extends StatelessWidget {
  const _SetupView({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(
              color: AppColors.ink,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.videocam_off_outlined,
                      size: 28,
                      color: Colors.white.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Belum ada stream',
                      style: AppType.inter(
                        12,
                        weight: 600,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Aplikasi tidak menyediakan video contoh',
                      style: AppType.inter(
                        10,
                        color: Colors.white.withValues(alpha: 0.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        AppSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hubungkan kamera greenhouse',
                style: AppType.fraunces(21, color: AppColors.ink),
              ),
              const SizedBox(height: 6),
              Text(
                'Masukkan alamat server kamera MJPEG milik Anda. URL WebSocket opsional untuk menerima kotak deteksi hama atau daun.',
                style: AppType.inter(12, color: AppColors.mute, height: 1.5),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.videocam_outlined, size: 18),
                  label: const Text('Atur URL kamera'),
                ),
              ),
              const SizedBox(height: 9),
              Text(
                'Aplikasi ini tidak memutar feed contoh dan tidak membuat deteksi palsu.',
                style: AppType.inter(10, color: AppColors.mute, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppSurface(
          padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yang perlu disiapkan',
                style: AppType.inter(12.5, weight: 650, color: AppColors.ink),
              ),
              const SizedBox(height: 10),
              const _Requirement(
                index: '1',
                text: 'Server MJPEG yang mengirim frame JPEG, biasanya di endpoint /video_feed.',
              ),
              const SizedBox(height: 9),
              const _Requirement(
                index: '2',
                text: 'WebSocket metadata deteksi dalam format JSON. Boleh dikosongkan bila hanya ingin melihat video.',
              ),
              const SizedBox(height: 9),
              const _Requirement(
                index: '3',
                text: 'Ponsel dan server berada di jaringan yang sama, atau server memakai HTTPS/WSS.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Requirement extends StatelessWidget {
  const _Requirement({required this.index, required this.text});

  final String index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.leafLight,
            shape: BoxShape.circle,
          ),
          child: Text(
            index,
            style: AppType.inter(
              10,
              weight: 650,
              color: AppColors.leafDark,
              height: 1.2,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppType.inter(11, color: AppColors.mute, height: 1.5),
          ),
        ),
      ],
    );
  }
}
