import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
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

    _controller = VisionController(
      settings: widget.settings,
    );

    if (widget.active) {
      unawaited(
        _controller.setActive(true),
      );
    }
  }

  @override
  void didUpdateWidget(VisionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    final streamChanged =
        widget.settings.normalizedVisionStreamUrl !=
            oldWidget.settings.normalizedVisionStreamUrl;

    final socketChanged =
        widget.settings.normalizedVisionSocketUrl !=
            oldWidget.settings.normalizedVisionSocketUrl;

    if (streamChanged || socketChanged) {
      _controller.updateSettings(widget.settings);
    }

    if (widget.active != oldWidget.active) {
      unawaited(
        _controller.setActive(widget.active),
      );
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

        final detections = _controller.detections;

        final pestCount = detections
            .where((item) => item.isPest)
            .length;

        final objectCount = detections.length;

        return RefreshIndicator(
          color: AppColors.forest,
          backgroundColor: AppColors.card,
          onRefresh: _controller.retry,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              16,
              14,
              16,
              28,
            ),
            children: [
              PageTitle(
                eyebrow: 'KAMERA GREENHOUSE',
                title: 'Webcam',
                subtitle: hasStream
                    ? _endpointLabel(
                  _controller.settings.visionStreamUrl,
                )
                    : 'Stream dan metadata belum diatur',
                trailing: _statusChip(
                  hasStream
                      ? _controller.streamStatus
                      : VisionLinkStatus.idle,
                  configured: hasStream,
                  idleLabel: hasStream
                      ? 'Nonaktif'
                      : 'Belum diatur',
                ),
              ),

              const SizedBox(height: 16),

              if (!hasStream)
                _SetupView(
                  onOpenSettings: widget.onOpenSettings,
                )
              else ...[
                _CameraViewport(
                  controller: _controller,
                ),

                const SizedBox(height: 12),

                _VisionMetrics(
                  streamStatus: _controller.streamStatus,
                  detectionStatus: _controller.detectionStatus,
                  hasMetadata: _controller.hasMetadata,
                  objectCount: objectCount,
                  pestCount: pestCount,
                ),

                if (pestCount > 0) ...[
                  const SizedBox(height: 12),

                  NoticeBanner(
                    title: 'Hama terdeteksi',
                    message:
                    'Metadata server menandai $pestCount '
                        'objek sebagai hama. Periksa tanaman '
                        'pada area kamera.',
                    tone: NoticeTone.error,
                  ),
                ],

                const SizedBox(height: 22),

                const SectionHeader(
                  title: 'Koneksi server',
                  caption: 'Status stream kamera dan metadata',
                ),

                const SizedBox(height: 10),

                _ConnectionCard(
                  controller: _controller,
                  onOpenSettings: widget.onOpenSettings,
                ),

                const SizedBox(height: 22),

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
      icon: Icons.sync_rounded,
    ),
    VisionLinkStatus.error => const StatusChip(
      label: 'Terputus',
      tone: ChipTone.danger,
      icon: Icons.link_off_rounded,
    ),
    VisionLinkStatus.idle => StatusChip(
      label: idleLabel,
      tone: ChipTone.neutral,
      icon: Icons.pause_circle_outline_rounded,
    ),
  };
}

String _endpointLabel(String raw) {
  final uri = Uri.tryParse(raw.trim());

  if (uri == null || uri.host.isEmpty) {
    return raw;
  }

  final authority = uri.hasPort
      ? '${uri.host}:${uri.port}'
      : uri.host;

  final path = uri.path;

  return path.isEmpty || path == '/'
      ? authority
      : '$authority${path.length > 44 ? '${path.substring(0, 44)}…' : path}';
}

class _VisionCard extends StatelessWidget {
  const _VisionCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({
    required this.icon,
    this.color = AppColors.leafDark,
    this.background = AppColors.leafLight,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Icon(
        icon,
        size: 18,
        color: color,
      ),
    );
  }
}

class _VisionMetrics extends StatelessWidget {
  const _VisionMetrics({
    required this.streamStatus,
    required this.detectionStatus,
    required this.hasMetadata,
    required this.objectCount,
    required this.pestCount,
  });

  final VisionLinkStatus streamStatus;
  final VisionLinkStatus detectionStatus;
  final bool hasMetadata;
  final int objectCount;
  final int pestCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _VisionMetricCard(
            icon: Icons.videocam_outlined,
            label: 'Kamera',
            value: _connectionLabel(streamStatus),
            color: _connectionColor(streamStatus),
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _VisionMetricCard(
            icon: Icons.hub_outlined,
            label: 'Metadata',
            value: !hasMetadata
                ? 'Belum diatur'
                : _connectionLabel(detectionStatus),
            color: !hasMetadata
                ? AppColors.mute
                : _connectionColor(detectionStatus),
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _VisionMetricCard(
            icon: Icons.center_focus_strong_outlined,
            label: 'Objek',
            value: '$objectCount',
            color: AppColors.leafDark,
          ),
        ),
      ],
    );
  }
}

class _VisionMetricCard extends StatelessWidget {
  const _VisionMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: 84,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: color,
          ),

          const SizedBox(height: 8),

          Text(
            label,
            style: AppType.caption(),
          ),

          const SizedBox(height: 2),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.numeric(
              13,
              weight: 700,
              color: color,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

String _connectionLabel(VisionLinkStatus status) {
  return switch (status) {
    VisionLinkStatus.live => 'Terhubung',
    VisionLinkStatus.connecting => 'Menyambung',
    VisionLinkStatus.error => 'Terputus',
    VisionLinkStatus.idle => 'Nonaktif',
  };
}

Color _connectionColor(VisionLinkStatus status) {
  return switch (status) {
    VisionLinkStatus.live => AppColors.success,
    VisionLinkStatus.connecting => AppColors.warning,
    VisionLinkStatus.error => AppColors.danger,
    VisionLinkStatus.idle => AppColors.mute,
  };
}

class _CameraViewport extends StatelessWidget {
  const _CameraViewport({
    required this.controller,
  });

  final VisionController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.streamStatus;

    return Semantics(
      label:
      'Tampilan stream kamera, status '
          '${_statusChip(status, configured: true).label}, '
          '${controller.detections.length} objek terdeteksi',
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(
                color: AppColors.ink,
                child: MjpegFrameView(
                  frames: controller.frame,
                ),
              ),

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
                    if (bytes != null) {
                      return const SizedBox.shrink();
                    }

                    return _WaitingOverlay(
                      status: status,
                    );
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
                child: _CameraStatusPill(
                  status: status,
                ),
              ),

              if (status == VisionLinkStatus.live)
                Positioned(
                  right: 10,
                  top: 10,
                  child: _FpsBadge(
                    fps: controller.fps,
                  ),
                ),

              if (status == VisionLinkStatus.live)
                const Positioned(
                  left: 10,
                  bottom: 10,
                  child: _CameraFeedLabel(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraStatusPill extends StatelessWidget {
  const _CameraStatusPill({
    required this.status,
  });

  final VisionLinkStatus status;

  @override
  Widget build(BuildContext context) {
    final isLive = status == VisionLinkStatus.live;

    final color = isLive
        ? AppColors.lime
        : status == VisionLinkStatus.error
        ? AppColors.dangerFill
        : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),

          const SizedBox(width: 6),

          Text(
            isLive
                ? 'LIVE'
                : status == VisionLinkStatus.connecting
                ? 'MENYAMBUNG'
                : status == VisionLinkStatus.error
                ? 'OFFLINE'
                : 'IDLE',
            style: AppType.inter(
              10.5,
              weight: 700,
              color: Colors.white,
              height: 1.1,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraFeedLabel extends StatelessWidget {
  const _CameraFeedLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_outlined,
            size: 13,
            color: AppColors.lime,
          ),

          const SizedBox(width: 5),

          Text(
            'Feed kamera',
            style: AppType.inter(
              10.5,
              weight: 600,
              color: Colors.white,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FpsBadge extends StatelessWidget {
  const _FpsBadge({
    required this.fps,
  });

  final ValueNotifier<int> fps;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: fps,
      builder: (context, value, _) {
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: AppColors.ink.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(AppRadius.chip),
          ),
          child: Text(
            '$value FPS',
            style: AppType.numeric(
              10.5,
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
  const _WaitingOverlay({
    required this.status,
  });

  final VisionLinkStatus status;

  @override
  Widget build(BuildContext context) {
    final isConnecting = status == VisionLinkStatus.connecting;

    final message = switch (status) {
      VisionLinkStatus.connecting => 'Menghubungkan ke kamera…',
      VisionLinkStatus.live => 'Stream terhubung. Menunggu frame pertama…',
      VisionLinkStatus.idle => 'Stream belum aktif.',
      VisionLinkStatus.error => 'Stream terputus.',
    };

    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.62),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isConnecting)
                const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.leafLight,
                  ),
                )
              else
                Icon(
                  Icons.videocam_outlined,
                  size: 26,
                  color: Colors.white.withValues(alpha: 0.8),
                ),

              const SizedBox(height: 10),

              Text(
                message,
                textAlign: TextAlign.center,
                style: AppType.inter(
                  12,
                  weight: 500,
                  color: Colors.white.withValues(alpha: 0.9),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreamErrorOverlay extends StatelessWidget {
  const _StreamErrorOverlay({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.ink.withValues(alpha: 0.88),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppRadius.inner),
                ),
                child: const Icon(
                  Icons.videocam_off_outlined,
                  size: 20,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Koneksi kamera terputus',
                style: AppType.inter(
                  13,
                  weight: 700,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                message,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  11.5,
                  color: Colors.white.withValues(alpha: 0.78),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 10),

              FilledButton.icon(
                onPressed: () => unawaited(onRetry()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(112, 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                  ),
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 16,
                ),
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
        controller.streamError != null ||
            controller.detectionError != null;

    return _VisionCard(
      padding: const EdgeInsets.fromLTRB(
        16,
        16,
        16,
        10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _IconTile(
                icon: Icons.router_outlined,
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Endpoint server',
                      style: AppType.heading(
                        14,
                        weight: 650,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      'Alamat stream dan metadata kamera',
                      style: AppType.caption(),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              _ConnectionIndicator(
                connected: controller.streamStatus ==
                    VisionLinkStatus.live,
              ),
            ],
          ),

          const SizedBox(height: 16),

          _LinkRow(
            icon: Icons.videocam_outlined,
            title: 'Stream MJPEG',
            detail: _endpointLabel(
              controller.settings.normalizedVisionStreamUrl,
            ),
            status: _statusChip(
              controller.streamStatus,
              configured: true,
            ),
            error: controller.streamError,
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              height: 1,
              color: AppColors.line,
            ),
          ),

          _LinkRow(
            icon: Icons.hub_outlined,
            title: 'Metadata deteksi',
            detail: controller.hasMetadata
                ? _endpointLabel(
              controller.settings.normalizedVisionSocketUrl,
            )
                : 'Tambahkan URL WebSocket untuk kotak deteksi.',
            status: controller.hasMetadata
                ? _statusChip(
              controller.detectionStatus,
              configured: true,
            )
                : const StatusChip(
              label: 'Opsional',
              tone: ChipTone.neutral,
              dense: true,
            ),
            error: controller.detectionError,
          ),

          if (!controller.hasMetadata) ...[
            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(AppRadius.inner),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: AppColors.mute,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'Tanpa metadata, video tetap dapat tampil '
                          'tanpa kotak dan label deteksi.',
                      style: AppType.caption(),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (hasError) ...[
            const SizedBox(height: 12),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => unawaited(controller.retry()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.forest,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 17,
                ),
                label: const Text('Hubungkan ulang'),
              ),
            ),
          ],

          const SizedBox(height: 4),

          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(
                Icons.tune_rounded,
                size: 16,
              ),
              label: const Text('Ubah URL kamera'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.leafDark,
                minimumSize: const Size(0, 44),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConnectionIndicator extends StatelessWidget {
  const _ConnectionIndicator({
    required this.connected,
  });

  final bool connected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: connected ? AppColors.success : AppColors.subtle,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({
    required this.icon,
    required this.title,
    required this.detail,
    required this.status,
    this.error,
  });

  final IconData icon;
  final String title;
  final String detail;
  final Widget status;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _IconTile(
          icon: icon,
          color: AppColors.mute,
          background: AppColors.cream,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppType.inter(
                  13,
                  weight: 650,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.caption(),
              ),

              if (error != null) ...[
                const SizedBox(height: 4),

                Text(
                  error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    11.5,
                    color: AppColors.danger,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(width: 8),

        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: status,
        ),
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
      ..sort(
            (a, b) => b.confidence.compareTo(a.confidence),
      );

    final visible = sorted.take(8).toList(growable: false);

    final remaining = sorted.length - visible.length;

    final pestCount = detections
        .where((detection) => detection.isPest)
        .length;

    return _VisionCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (controller.hasMetadata) ...[
            Row(
              children: [
                Expanded(
                  child: _DetectionOverviewValue(
                    label: 'Objek',
                    value: '${detections.length}',
                  ),
                ),

                Container(
                  width: 1,
                  height: 28,
                  color: AppColors.line,
                ),

                const SizedBox(width: 14),

                Expanded(
                  child: _DetectionOverviewValue(
                    label: 'Hama',
                    value: '$pestCount',
                    color: pestCount > 0
                        ? AppColors.danger
                        : AppColors.leafDark,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            const Divider(
              height: 1,
              color: AppColors.line,
            ),

            const SizedBox(height: 14),
          ],

          if (!controller.hasMetadata)
            _MetadataMissing(
              onOpenSettings: onOpenSettings,
            )
          else if (controller.detectionStatus ==
              VisionLinkStatus.error)
            _MetadataError(
              message:
              controller.detectionError ??
                  'Koneksi metadata terputus dari server.',
            )
          else if (detections.isEmpty)
              _NoDetections(
                waiting: controller.lastMetadataAt == null,
                connecting: controller.detectionStatus ==
                    VisionLinkStatus.connecting,
              )
            else
              Column(
                children: [
                  for (var index = 0;
                  index < visible.length;
                  index++) ...[
                    _DetectionRow(
                      detection: visible[index],
                    ),

                    if (index != visible.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(
                          height: 1,
                          color: AppColors.line,
                        ),
                      ),
                  ],
                ],
              ),

          if (remaining > 0) ...[
            const SizedBox(height: 12),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.cream,
                borderRadius: BorderRadius.circular(AppRadius.inner),
              ),
              child: Text(
                '+$remaining objek lain tetap digambar pada video.',
                style: AppType.caption(),
              ),
            ),
          ],

          if (controller.hasMetadata) ...[
            const SizedBox(height: 14),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 14,
                  color: AppColors.mute,
                ),

                const SizedBox(width: 6),

                Expanded(
                  child: Text(
                    'Kotak dan label berasal dari metadata server. '
                        'Aplikasi tidak menjalankan model deteksi sendiri.',
                    style: AppType.caption(),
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

class _DetectionOverviewValue extends StatelessWidget {
  const _DetectionOverviewValue({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          value,
          style: AppType.numeric(
            22,
            weight: 750,
            color: color ?? AppColors.ink,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            label,
            style: AppType.caption(),
          ),
        ),
      ],
    );
  }
}

class _DetectionRow extends StatelessWidget {
  const _DetectionRow({
    required this.detection,
  });

  final Detection detection;

  @override
  Widget build(BuildContext context) {
    final pest = detection.isPest;

    return Row(
      children: [
        _IconTile(
          icon: pest
              ? Icons.bug_report_outlined
              : Icons.crop_free_rounded,
          color: pest
              ? AppColors.danger
              : AppColors.leafDark,
          background: pest
              ? AppColors.dangerSoft
              : AppColors.leafLight,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                detection.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  13,
                  weight: 650,
                  height: 1.25,
                ),
              ),

              const SizedBox(height: 2),

              Text(
                pest
                    ? 'Ditandai sebagai hama'
                    : 'Objek terdeteksi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppType.caption(),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              detection.confidence.toStringAsFixed(2),
              style: AppType.numeric(
                13,
                weight: 700,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              'Keyakinan',
              style: AppType.caption(size: 11),
            ),
          ],
        ),

        const SizedBox(width: 8),

        StatusChip(
          label: pest ? 'Hama' : 'Objek',
          tone: pest
              ? ChipTone.danger
              : ChipTone.neutral,
          dense: true,
        ),
      ],
    );
  }
}

class _MetadataMissing extends StatelessWidget {
  const _MetadataMissing({
    required this.onOpenSettings,
  });

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _IconTile(
          icon: Icons.hub_outlined,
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
                style: AppType.heading(
                  14,
                  weight: 650,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                'Video dapat diputar tanpa metadata. '
                    'Tambahkan URL WebSocket untuk menerima '
                    'kotak dan label deteksi.',
                style: AppType.body(
                  size: 12.5,
                  color: AppColors.mute,
                ),
              ),

              const SizedBox(height: 4),

              PressScale(
                onTap: onOpenSettings,
                haptic: false,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: 44,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Atur URL metadata',
                        style: AppType.inter(
                          12.5,
                          weight: 700,
                          color: AppColors.leafDark,
                        ),
                      ),

                      const SizedBox(width: 5),

                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: AppColors.leafDark,
                      ),
                    ],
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
  const _MetadataError({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.inner),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.link_off_rounded,
            size: 18,
            color: AppColors.danger,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              message,
              style: AppType.inter(
                12.5,
                color: AppColors.ink,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NoDetections extends StatelessWidget {
  const _NoDetections({
    required this.waiting,
    required this.connecting,
  });

  final bool waiting;
  final bool connecting;

  @override
  Widget build(BuildContext context) {
    final title = waiting
        ? (connecting
        ? 'Menunggu metadata'
        : 'Belum ada pesan metadata')
        : 'Tidak ada objek terdeteksi';

    final message = waiting
        ? 'Kotak deteksi akan muncul setelah server '
        'mengirim pesan WebSocket.'
        : 'Server tidak menandai objek pada pesan terakhir.';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(AppRadius.inner),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconTile(
            icon: waiting
                ? Icons.hourglass_empty_rounded
                : Icons.search_off_rounded,
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppType.heading(
                    14,
                    weight: 650,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  message,
                  style: AppType.body(
                    size: 12.5,
                    color: AppColors.mute,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SetupView extends StatelessWidget {
  const _SetupView({
    required this.onOpenSettings,
  });

  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(AppRadius.card),
            border: Border.all(color: AppColors.line),
          ),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.inner),
                    ),
                    child: Icon(
                      Icons.videocam_off_outlined,
                      size: 24,
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Text(
                    'Belum ada stream',
                    style: AppType.inter(
                      13,
                      weight: 650,
                      color: Colors.white.withValues(alpha: 0.92),
                    ),
                  ),

                  const SizedBox(height: 3),

                  Text(
                    'Aplikasi tidak menyediakan video contoh',
                    textAlign: TextAlign.center,
                    style: AppType.inter(
                      11.5,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(height: 12),

        _VisionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const _IconTile(
                    icon: Icons.center_focus_strong_rounded,
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Hubungkan kamera greenhouse',
                      style: AppType.heading(
                        16,
                        weight: 650,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              Text(
                'Masukkan alamat server kamera MJPEG milik Anda. '
                    'URL WebSocket opsional untuk menerima kotak '
                    'deteksi hama atau daun.',
                style: AppType.body(
                  size: 12.5,
                  color: AppColors.mute,
                ),
              ),

              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenSettings,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  icon: const Icon(
                    Icons.videocam_outlined,
                    size: 18,
                  ),
                  label: const Text('Atur URL kamera'),
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Aplikasi tidak memutar feed contoh dan tidak '
                    'membuat deteksi palsu.',
                style: AppType.caption(),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        _VisionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yang perlu disiapkan',
                style: AppType.heading(
                  14,
                  weight: 650,
                ),
              ),

              const SizedBox(height: 12),

              const _Requirement(
                index: '1',
                text:
                'Server MJPEG yang mengirim frame JPEG, '
                    'biasanya di endpoint /video_feed.',
              ),

              const SizedBox(height: 12),

              const _Requirement(
                index: '2',
                text:
                'WebSocket metadata deteksi dalam format JSON. '
                    'Boleh dikosongkan bila hanya ingin melihat video.',
              ),

              const SizedBox(height: 12),

              const _Requirement(
                index: '3',
                text:
                'Ponsel dan server berada di jaringan yang sama, '
                    'atau server memakai HTTPS/WSS.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Requirement extends StatelessWidget {
  const _Requirement({
    required this.index,
    required this.text,
  });

  final String index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: AppColors.leafLight,
            shape: BoxShape.circle,
          ),
          child: Text(
            index,
            style: AppType.numeric(
              11.5,
              weight: 700,
              color: AppColors.leafDark,
              height: 1.2,
            ),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Text(
            text,
            style: AppType.body(
              size: 12.5,
              color: AppColors.mute,
            ),
          ),
        ),
      ],
    );
  }
}
