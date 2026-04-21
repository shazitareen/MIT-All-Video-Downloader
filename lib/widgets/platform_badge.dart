import 'package:flutter/material.dart';
import '../utils/platform_detector.dart';

class PlatformBadge extends StatelessWidget {
  final PlatformInfo platform;
  final bool showLabel;
  final double size;

  const PlatformBadge({
    super.key,
    required this.platform,
    this.showLabel = true,
    this.size = 36,
  });

  @override
  Widget build(BuildContext context) {
    if (platform.key.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: showLabel
          ? const EdgeInsets.symmetric(horizontal: 12, vertical: 6)
          : EdgeInsets.all(size * 0.2),
      decoration: BoxDecoration(
        color: Color(platform.color).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(showLabel ? 20 : size / 2),
        border: Border.all(
          color: Color(platform.color).withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(platform.icon,
              style: TextStyle(fontSize: showLabel ? 14 : size * 0.5)),
          if (showLabel) ...[
            const SizedBox(width: 6),
            Text(
              platform.name,
              style: TextStyle(
                color: Color(platform.color),
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class SupportedPlatformsRow extends StatelessWidget {
  const SupportedPlatformsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final platforms = [
      const PlatformInfo(
          name: 'TikTok', key: 'tiktok', icon: '🎵', color: 0xFFFF0050),
      const PlatformInfo(
          name: 'Instagram', key: 'instagram', icon: '📸', color: 0xFFE1306C),
      const PlatformInfo(
          name: 'Facebook', key: 'facebook', icon: '👥', color: 0xFF1877F2),
      const PlatformInfo(
          name: 'Twitter', key: 'twitter', icon: '🐦', color: 0xFF1DA1F2),
      const PlatformInfo(name: 'Vimeo', key: 'vimeo', icon: '🎬', color: 0xFF1AB7EA),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.center,
      children: platforms.map((p) => _PlatformDot(platform: p)).toList(),
    );
  }
}

class _PlatformDot extends StatelessWidget {
  final PlatformInfo platform;
  const _PlatformDot({required this.platform});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: platform.name,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Color(platform.color).withValues(alpha: 0.15),
          shape: BoxShape.circle,
          border: Border.all(
            color: Color(platform.color).withValues(alpha: 0.4),
          ),
        ),
        child: Center(
          child: Text(platform.icon, style: const TextStyle(fontSize: 18)),
        ),
      ),
    );
  }
}
