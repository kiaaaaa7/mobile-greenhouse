
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme/app_colors.dart';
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

// ============================================================
// VISION SCREEN
// ============================================================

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

  // ==========================================================
  // INIT
  // ==========================================================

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

  // ==========================================================
  // UPDATE SETTINGS / ACTIVE STATE
  // ==========================================================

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

  // ==========================================================
  // DISPOSE
  // ==========================================================

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // ==========================================================
  // BUILD
  // ==========================================================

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
          color: AppColors.leaf,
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
              // ------------------------------------------------
              // PAGE HEADER
              // ------------------------------------------------

              PageTitle(
                eyebrow: 'Vision Hub',
                title: 'Kamera & deteksi',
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

              const SizedBox(height: 17),

              // ------------------------------------------------
              // CAMERA SETUP OR LIVE VIEW
              // ------------------------------------------------

              if (!hasStream)
                _SetupView(
                  onOpenSettings: widget.onOpenSettings,
                )
              else ...[
                _CameraViewport(
                  controller: _controller,
                ),

                const SizedBox(height: 13),

                // ----------------------------------------------
                // LIVE METRICS
                // ----------------------------------------------

                _VisionMetrics(
                  streamStatus: _controller.streamStatus,
                  detectionStatus: _controller.detectionStatus,
                  hasMetadata: _controller.hasMetadata,
                  objectCount: objectCount,
                  pestCount: pestCount,
                ),

                // ----------------------------------------------
                // PEST ALERT
                // ----------------------------------------------

                if (pestCount > 0) ...[
                  const SizedBox(height: 13),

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

                // ----------------------------------------------
                // CONNECTION SECTION
                // ----------------------------------------------

                const _VisionSectionHeading(
                  eyebrow: 'NETWORK',
                  title: 'Koneksi server',
                  subtitle: 'Status stream kamera dan metadata',
                ),

                const SizedBox(height: 11),

                _ConnectionCard(
                  controller: _controller,
                  onOpenSettings: widget.onOpenSettings,
                ),

                const SizedBox(height: 23),

                // ----------------------------------------------
                // DETECTION SECTION
                // ----------------------------------------------

                SectionHeader(
                  title: 'Deteksi terakhir',
                  caption: _controller.hasMetadata
                      ? (_controller.lastMetadataAt == null
                      ? 'Menunggu metadata dari server'
                      : 'Diperbarui ${Fmt.relative(_controller.lastMetadataAt)}')
                      : 'WebSocket metadata belum diatur',
                ),

                const SizedBox(height: 11),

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

// ============================================================
// STATUS CHIP
// ============================================================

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

// ============================================================
// ENDPOINT LABEL
// ============================================================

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

// ============================================================
// VISION SECTION HEADING
// ============================================================

class _VisionSectionHeading extends StatelessWidget {
  const _VisionSectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 3,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.leaf,
            borderRadius: BorderRadius.circular(5),
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                eyebrow,
                style: AppType.inter(
                  8.5,
                  weight: 700,
                  color: AppColors.leafDark,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                title,
                style: AppType.fraunces(
                  18,
                  weight: 600,
                  color: AppColors.ink,
                  height: 1.1,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                subtitle,
                style: AppType.inter(
                  10,
                  color: AppColors.mute,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================
// VISION METRICS
// ============================================================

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

// ============================================================
// VISION METRIC CARD
// ============================================================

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
        minHeight: 78,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(14),
          topRight: Radius.circular(9),
          bottomLeft: Radius.circular(9),
          bottomRight: Radius.circular(14),
        ),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.75),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 17,
            color: color,
          ),

          const SizedBox(height: 7),

          Text(
            label,
            style: AppType.inter(
              8.5,
              weight: 500,
              color: AppColors.mute,
            ),
          ),

          const SizedBox(height: 2),

          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppType.inter(
              10,
              weight: 700,
              color: color,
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
    VisionLinkStatus.live => AppColors.leafDark,
    VisionLinkStatus.connecting => AppColors.warning,
    VisionLinkStatus.error => AppColors.danger,
    VisionLinkStatus.idle => AppColors.mute,
  };
}

// ============================================================
// CAMERA VIEWPORT
// ============================================================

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
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(23),
            topRight: Radius.circular(13),
            bottomLeft: Radius.circular(13),
            bottomRight: Radius.circular(23),
          ),
          border: Border.all(
            color: AppColors.forest.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 7),
            ),
          ],
        ),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // ----------------------------------------------
              // MJPEG FRAME
              // ----------------------------------------------

              ColoredBox(
                color: AppColors.ink,
                child: MjpegFrameView(
                  frames: controller.frame,
                ),
              ),

              // ----------------------------------------------
              // DETECTION OVERLAY
              // ----------------------------------------------

              ValueListenableBuilder<Size?>(
                valueListenable: controller.frameSize,
                builder: (context, frameSize, _) {
                  return DetectionOverlay(
                    detections: controller.detections,
                    frameSize: frameSize,
                  );
                },
              ),

              // ----------------------------------------------
              // WAITING STATE
              // ----------------------------------------------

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

              // ----------------------------------------------
              // ERROR STATE
              // ----------------------------------------------

              if (status == VisionLinkStatus.error)
                _StreamErrorOverlay(
                  message:
                  controller.streamError ??
                      'Stream kamera terputus dari server.',
                  onRetry: controller.retry,
                ),

              // ----------------------------------------------
              // CAMERA FRAME DECORATION
              // ----------------------------------------------

              IgnorePointer(
                child: CustomPaint(
                  painter: _CameraFramePainter(
                    color: Colors.white.withValues(alpha: 0.42),
                  ),
                ),
              ),

              // ----------------------------------------------
              // TOP STATUS
              // ----------------------------------------------

              Positioned(
                left: 11,
                top: 11,
                child: _CameraStatusPill(
                  status: status,
                ),
              ),

              // ----------------------------------------------
              // FPS
              // ----------------------------------------------

              if (status == VisionLinkStatus.live)
                Positioned(
                  right: 11,
                  top: 11,
                  child: _FpsBadge(
                    fps: controller.fps,
                  ),
                ),

              // ----------------------------------------------
              // BOTTOM CAMERA LABEL
              // ----------------------------------------------

              if (status == VisionLinkStatus.live)
                Positioned(
                  left: 12,
                  bottom: 11,
                  child: _CameraFeedLabel(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// CAMERA FRAME PAINTER
// ============================================================

class _CameraFramePainter extends CustomPainter {
  const _CameraFramePainter({
    required this.color,
  });

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const length = 17.0;
    const inset = 8.0;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();

    // Top-left corner.
    path
      ..moveTo(inset, inset + length)
      ..lineTo(inset, inset)
      ..lineTo(inset + length, inset);

    // Top-right corner.
    path
      ..moveTo(size.width - inset - length, inset)
      ..lineTo(size.width - inset, inset)
      ..lineTo(size.width - inset, inset + length);

    // Bottom-left corner.
    path
      ..moveTo(inset, size.height - inset - length)
      ..lineTo(inset, size.height - inset)
      ..lineTo(inset + length, size.height - inset);

    // Bottom-right corner.
    path
      ..moveTo(
        size.width - inset - length,
        size.height - inset,
      )
      ..lineTo(
        size.width - inset,
        size.height - inset,
      )
      ..lineTo(
        size.width - inset,
        size.height - inset - length,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _CameraFramePainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

// ============================================================
// CAMERA STATUS PILL
// ============================================================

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
        ? AppColors.danger
        : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.12),
        ),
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
                ? 'CONNECTING'
                : status == VisionLinkStatus.error
                ? 'OFFLINE'
                : 'IDLE',
            style: AppType.inter(
              8,
              weight: 700,
              color: Colors.white,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CAMERA FEED LABEL
// ============================================================

class _CameraFeedLabel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_outlined,
            size: 12,
            color: AppColors.lime,
          ),

          const SizedBox(width: 5),

          Text(
            'CAMERA FEED',
            style: AppType.inter(
              8,
              weight: 600,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// FPS BADGE
// ============================================================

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
            color: AppColors.ink.withValues(alpha: 0.68),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.10),
            ),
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

// ============================================================
// WAITING OVERLAY
// ============================================================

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
                SizedBox.square(
                  dimension: 21,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.leafLight.withValues(alpha: 0.95),
                  ),
                )
              else
                Icon(
                  Icons.videocam_outlined,
                  size: 25,
                  color: Colors.white.withValues(alpha: 0.78),
                ),

              const SizedBox(height: 11),

              Text(
                message,
                textAlign: TextAlign.center,
                style: AppType.inter(
                  11,
                  weight: 500,
                  color: Colors.white.withValues(alpha: 0.88),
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

// ============================================================
// STREAM ERROR OVERLAY
// ============================================================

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
      color: AppColors.ink.withValues(alpha: 0.86),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.videocam_off_outlined,
                  size: 22,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 10),

              Text(
                'Koneksi kamera terputus',
                style: AppType.inter(
                  12,
                  weight: 700,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                message,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  10,
                  color: Colors.white.withValues(alpha: 0.72),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 12),

              FilledButton.icon(
                onPressed: () => unawaited(onRetry()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.leaf,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(105, 38),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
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

// ============================================================
// CONNECTION CARD
// ============================================================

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

    return AppSurface(
      padding: const EdgeInsets.fromLTRB(
        14,
        14,
        14,
        11,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.leafLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.router_outlined,
                  color: AppColors.leafDark,
                  size: 17,
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Server connection',
                      style: AppType.inter(
                        13,
                        weight: 700,
                        color: AppColors.ink,
                      ),
                    ),

                    const SizedBox(height: 2),

                    Text(
                      'Endpoint komunikasi kamera',
                      style: AppType.inter(
                        9.5,
                        color: AppColors.mute,
                      ),
                    ),
                  ],
                ),
              ),

              _ConnectionIndicator(
                connected: controller.streamStatus ==
                    VisionLinkStatus.live,
              ),
            ],
          ),

          const SizedBox(height: 14),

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
            padding: EdgeInsets.symmetric(vertical: 11),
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
            const SizedBox(height: 10),

            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.page,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: AppColors.mute,
                  ),

                  const SizedBox(width: 7),

                  Expanded(
                    child: Text(
                      'Tanpa metadata, video tetap dapat tampil '
                          'tanpa kotak dan label deteksi.',
                      style: AppType.inter(
                        9.5,
                        color: AppColors.mute,
                        height: 1.4,
                      ),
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
                  minimumSize: const Size(0, 42),
                ),
                icon: const Icon(
                  Icons.refresh_rounded,
                  size: 17,
                ),
                label: const Text('Hubungkan ulang'),
              ),
            ),
          ],

          const SizedBox(height: 7),

          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(
                Icons.tune_rounded,
                size: 15,
              ),
              label: const Text('Ubah URL kamera'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.leafDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// CONNECTION INDICATOR
// ============================================================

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
        color: connected
            ? AppColors.leaf
            : AppColors.mute.withValues(alpha: 0.35),
        shape: BoxShape.circle,
        boxShadow: connected
            ? [
          BoxShadow(
            color: AppColors.leaf.withValues(alpha: 0.28),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ]
            : null,
      ),
    );
  }
}

// ============================================================
// LINK ROW
// ============================================================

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
        Container(
          width: 31,
          height: 31,
          decoration: BoxDecoration(
            color: AppColors.page,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(
            icon,
            size: 16,
            color: AppColors.leafDark,
          ),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppType.inter(
                  11.5,
                  weight: 650,
                  color: AppColors.ink,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                detail,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppType.inter(
                  9.5,
                  color: AppColors.mute,
                  height: 1.35,
                ),
              ),

              if (error != null) ...[
                const SizedBox(height: 5),

                Text(
                  error!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppType.inter(
                    9.5,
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

// ============================================================
// DETECTIONS CARD
// ============================================================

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

    return AppSurface(
      padding: const EdgeInsets.fromLTRB(
        14,
        14,
        14,
        13,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ----------------------------------------------
          // DETECTION OVERVIEW
          // ----------------------------------------------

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

                const SizedBox(width: 13),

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

            Divider(
              height: 1,
              color: AppColors.line.withValues(alpha: 0.8),
            ),

            const SizedBox(height: 13),
          ],

          // ----------------------------------------------
          // METADATA NOT CONFIGURED
          // ----------------------------------------------

          if (!controller.hasMetadata)
            _MetadataMissing(
              onOpenSettings: onOpenSettings,
            )

          // ----------------------------------------------
          // METADATA ERROR
          // ----------------------------------------------

          else if (controller.detectionStatus ==
              VisionLinkStatus.error)
            _MetadataError(
              message:
              controller.detectionError ??
                  'Koneksi metadata terputus dari server.',
            )

          // ----------------------------------------------
          // EMPTY DETECTION
          // ----------------------------------------------

          else if (detections.isEmpty)
              _NoDetections(
                waiting: controller.lastMetadataAt == null,
                connecting: controller.detectionStatus ==
                    VisionLinkStatus.connecting,
              )

            // ----------------------------------------------
            // DETECTION LIST
            // ----------------------------------------------

            else
              Column(
                children: [
                  for (var index = 0;
                  index < visible.length;
                  index++) ...[
                    _DetectionRow(
                      detection: visible[index],
                      index: index,
                    ),

                    if (index != visible.length - 1)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 11),
                        child: Divider(
                          height: 1,
                          color: AppColors.line,
                        ),
                      ),
                  ],
                ],
              ),

          // ----------------------------------------------
          // REMAINING OBJECTS
          // ----------------------------------------------

          if (remaining > 0) ...[
            const SizedBox(height: 11),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: AppColors.page,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '+$remaining objek lain tetap digambar pada video.',
                style: AppType.inter(
                  9.5,
                  color: AppColors.mute,
                ),
              ),
            ),
          ],

          // ----------------------------------------------
          // SOURCE INFORMATION
          // ----------------------------------------------

          if (controller.hasMetadata) ...[
            const SizedBox(height: 13),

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
                    'Kotak dan label berasal dari metadata server. '
                        'Aplikasi tidak menjalankan model deteksi sendiri.',
                    style: AppType.inter(
                      9,
                      color: AppColors.mute,
                      height: 1.45,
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

// ============================================================
// DETECTION OVERVIEW VALUE
// ============================================================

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
            20,
            weight: 700,
            color: color ?? AppColors.ink,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            label,
            style: AppType.inter(
              9.5,
              weight: 500,
              color: AppColors.mute,
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// DETECTION ROW
// ============================================================

class _DetectionRow extends StatelessWidget {
  const _DetectionRow({
    required this.detection,
    required this.index,
  });

  final Detection detection;
  final int index;

  @override
  Widget build(BuildContext context) {
    final pest = detection.isPest;

    return Row(
      children: [
        AppIconTile(
          icon: pest
              ? Icons.bug_report_outlined
              : Icons.crop_free_rounded,
          size: 31,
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
                  11.5,
                  weight: 650,
                  color: AppColors.ink,
                  height: 1.25,
                ),
              ),

              const SizedBox(height: 3),

              Text(
                pest
                    ? 'Ditandai sebagai hama'
                    : 'Objek terdeteksi',
                style: AppType.inter(
                  9,
                  color: AppColors.mute,
                  height: 1.25,
                ),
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
                11.5,
                weight: 700,
                color: AppColors.ink,
              ),
            ),

            const SizedBox(height: 2),

            Text(
              'CONFIDENCE',
              style: AppType.inter(
                7,
                weight: 600,
                color: AppColors.mute,
              ),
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

// ============================================================
// METADATA MISSING
// ============================================================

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
        const AppIconTile(
          icon: Icons.hub_outlined,
          size: 31,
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
                style: AppType.inter(
                  11.5,
                  weight: 650,
                  color: AppColors.ink,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                'Video dapat diputar tanpa metadata. '
                    'Tambahkan URL WebSocket untuk menerima '
                    'kotak dan label deteksi.',
                style: AppType.inter(
                  10,
                  color: AppColors.mute,
                  height: 1.45,
                ),
              ),

              const SizedBox(height: 6),

              PressScale(
                onTap: onOpenSettings,
                haptic: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Atur URL metadata',
                        style: AppType.inter(
                          10.5,
                          weight: 700,
                          color: AppColors.leafDark,
                        ),
                      ),

                      const SizedBox(width: 5),

                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 13,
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

// ============================================================
// METADATA ERROR
// ============================================================

class _MetadataError extends StatelessWidget {
  const _MetadataError({
    required this.message,
  });

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.link_off_rounded,
            size: 17,
            color: AppColors.danger,
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Text(
              message,
              style: AppType.inter(
                10.5,
                color: AppColors.danger,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// NO DETECTIONS
// ============================================================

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
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 15,
      ),
      decoration: BoxDecoration(
        color: AppColors.page,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: AppColors.line.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconTile(
            icon: waiting
                ? Icons.hourglass_empty_rounded
                : Icons.search_off_rounded,
            size: 31,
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
                  style: AppType.inter(
                    11.5,
                    weight: 650,
                    color: AppColors.ink,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  message,
                  style: AppType.inter(
                    10,
                    color: AppColors.mute,
                    height: 1.45,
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

// ============================================================
// SETUP VIEW
// ============================================================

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
        // ----------------------------------------------------
        // EMPTY CAMERA VIEW
        // ----------------------------------------------------

        Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(23),
              topRight: Radius.circular(13),
              bottomLeft: Radius.circular(13),
              bottomRight: Radius.circular(23),
            ),
          ),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Stack(
              children: [
                Positioned(
                  right: -34,
                  top: -46,
                  child: Container(
                    width: 142,
                    height: 142,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.06),
                        width: 22,
                      ),
                    ),
                  ),
                ),

                Positioned(
                  left: -50,
                  bottom: -86,
                  child: Container(
                    width: 174,
                    height: 174,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.leaf.withValues(alpha: 0.12),
                    ),
                  ),
                ),

                Positioned.fill(
                  child: CustomPaint(
                    painter: _CameraFramePainter(
                      color: Colors.white.withValues(alpha: 0.28),
                    ),
                  ),
                ),

                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 49,
                        height: 49,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.12),
                          ),
                        ),
                        child: Icon(
                          Icons.videocam_off_outlined,
                          size: 25,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                      ),

                      const SizedBox(height: 10),

                      Text(
                        'Belum ada stream',
                        style: AppType.inter(
                          12,
                          weight: 650,
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                      ),

                      const SizedBox(height: 3),

                      Text(
                        'Aplikasi tidak menyediakan video contoh',
                        style: AppType.inter(
                          9.5,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 14),

        // ----------------------------------------------------
        // SETUP INSTRUCTIONS
        // ----------------------------------------------------

        AppSurface(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: AppColors.leafLight,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.center_focus_strong_rounded,
                      color: AppColors.leafDark,
                      size: 19,
                    ),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      'Hubungkan kamera greenhouse',
                      style: AppType.fraunces(
                        20,
                        weight: 600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 9),

              Text(
                'Masukkan alamat server kamera MJPEG milik Anda. '
                    'URL WebSocket opsional untuk menerima kotak '
                    'deteksi hama atau daun.',
                style: AppType.inter(
                  10.5,
                  color: AppColors.mute,
                  height: 1.5,
                ),
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onOpenSettings,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.forest,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 45),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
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
                style: AppType.inter(
                  9.5,
                  color: AppColors.mute,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 13),

        // ----------------------------------------------------
        // REQUIREMENTS
        // ----------------------------------------------------

        AppSurface(
          padding: const EdgeInsets.fromLTRB(
            15,
            14,
            15,
            15,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yang perlu disiapkan',
                style: AppType.inter(
                  12,
                  weight: 700,
                  color: AppColors.ink,
                ),
              ),

              const SizedBox(height: 12),

              const _Requirement(
                index: '1',
                text:
                'Server MJPEG yang mengirim frame JPEG, '
                    'biasanya di endpoint /video_feed.',
              ),

              const SizedBox(height: 11),

              const _Requirement(
                index: '2',
                text:
                'WebSocket metadata deteksi dalam format JSON. '
                    'Boleh dikosongkan bila hanya ingin melihat video.',
              ),

              const SizedBox(height: 11),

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

// ============================================================
// REQUIREMENT ITEM
// ============================================================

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
            style: AppType.inter(
              9.5,
              weight: 700,
              color: AppColors.leafDark,
              height: 1.2,
            ),
          ),
        ),

        const SizedBox(width: 9),

        Expanded(
          child: Text(
            text,
            style: AppType.inter(
              10,
              color: AppColors.mute,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
