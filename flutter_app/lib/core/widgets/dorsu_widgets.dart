import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Soft peach gradient backdrop seen at the top of every screen in the UI reference.
class PeachHeaderBackdrop extends StatelessWidget {
  final Widget child;
  final double height;

  const PeachHeaderBackdrop({
    super.key,
    required this.child,
    this.height = 220,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          height: height,
          decoration: const BoxDecoration(
            gradient: AppColors.headerWashGradient,
          ),
        ),
        child,
      ],
    );
  }
}

/// Circular translucent notification button in the top-right corner of the UI reference.
class HeaderNotificationButton extends StatelessWidget {
  final VoidCallback onPressed;
  final int unreadCount;

  const HeaderNotificationButton({
    super.key,
    required this.onPressed,
    this.unreadCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.notifications_none_rounded,
                size: 22,
                color: AppColors.textPrimary,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: 10,
                  right: 11,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 16-segment semi-circular emerald arc gauge directly inspired by the
/// Dashboard "86% Completion Rate" widget in the UI reference.
class SegmentedAttendanceGauge extends StatelessWidget {
  final double percentage; // 0.0 to 1.0
  final String centerSubtitle;
  final int segments;

  const SegmentedAttendanceGauge({
    super.key,
    required this.percentage,
    this.centerSubtitle = 'Attendance Rate',
    this.segments = 16,
  });

  @override
  Widget build(BuildContext context) {
    final pctInt = (percentage.clamp(0.0, 1.0) * 100).round();
    return SizedBox(
      height: 118,
      width: double.infinity,
      child: CustomPaint(
        painter: _SegmentedArcPainter(
          percentage: percentage.clamp(0.0, 1.0),
          segments: segments,
        ),
        child: Align(
          alignment: const Alignment(0, 0.55),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$pctInt%',
                style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontSize: 26,
                      height: 1.05,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                centerSubtitle,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedArcPainter extends CustomPainter {
  final double percentage;
  final int segments;

  _SegmentedArcPainter({
    required this.percentage,
    required this.segments,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.86);
    final radius = math.min(size.width * 0.42, size.height * 0.72);
    const totalAngle = math.pi * 1.06;
    const startAngle = math.pi - (totalAngle - math.pi) / 2;
    const gapRadians = 0.045;
    final segmentSweep = (totalAngle - (gapRadians * (segments - 1))) / segments;
    final activeSegments = (percentage * segments).round();

    for (int i = 0; i < segments; i++) {
      final paint = Paint()
        ..color = i < activeSegments ? AppColors.success : AppColors.successTrack
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.butt;

      final segStart = startAngle + i * (segmentSweep + gapRadians);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        segStart,
        segmentSweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentedArcPainter oldDelegate) {
    return oldDelegate.percentage != percentage || oldDelegate.segments != segments;
  }
}

/// Square icon tile used in the "Quick Actions / Categories" horizontal strip.
class QuickCategoryTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const QuickCategoryTile({
    super.key,
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              gradient: isActive ? AppColors.primaryTileGradient : null,
              color: isActive ? null : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: isActive
                  ? null
                  : Border.all(color: AppColors.borderSubtle, width: 1),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              icon,
              size: 23,
              color: isActive ? Colors.white : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              color: isActive ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Clean elevated card container matching the white rounded cards in the UI reference.
class DorsuCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  const DorsuCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.borderSubtle, width: 1),
      ),
      child: child,
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: content,
      ),
    );
  }
}

/// Compact tag chip used inside class schedule / attendance cards (matches the
/// subtle gray metadata tags inside the reference job cards).
class SubtleTagChip extends StatelessWidget {
  final String text;
  final Color? backgroundColor;
  final Color? textColor;

  const SubtleTagChip({
    super.key,
    required this.text,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: textColor ?? AppColors.textPrimary,
        ),
      ),
    );
  }
}
