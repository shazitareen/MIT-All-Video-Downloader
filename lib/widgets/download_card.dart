import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../models/download_item.dart';
import '../utils/app_theme.dart';

class DownloadCard extends StatelessWidget {
  final DownloadItem item;
  final VoidCallback? onOpen;
  final VoidCallback? onDelete;
  final VoidCallback? onShare;

  const DownloadCard({
    super.key,
    required this.item,
    this.onOpen,
    this.onDelete,
    this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Thumbnail
                _buildThumbnail(),
                const SizedBox(width: 12),
                // Info
                Expanded(child: _buildInfo()),
                // Actions
                _buildActions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 72,
        height: 72,
        color: AppTheme.bgSecondary,
        child: item.thumbnailUrl != null
            ? CachedNetworkImage(
                imageUrl: item.thumbnailUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => const _ThumbnailPlaceholder(),
                errorWidget: (_, __, ___) => _ThumbnailFallback(item: item),
              )
            : _ThumbnailFallback(item: item),
      ),
    );
  }

  Widget _buildInfo() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.title,
          style: const TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(item.platformIcon, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 4),
            Text(
              item.platform,
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 11),
            ),
            const SizedBox(width: 8),
            Container(
              width: 3,
              height: 3,
              decoration: const BoxDecoration(
                color: AppTheme.textMuted,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              item.quality,
              style: const TextStyle(
                color: AppTheme.accentGreen,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Text(
              DateFormat('MMM d, yyyy').format(item.downloadedAt),
              style: const TextStyle(
                  color: AppTheme.textMuted, fontSize: 10),
            ),
            if (item.fileSizeBytes > 0) ...[
              const SizedBox(width: 8),
              Text(
                '• ${item.formattedSize}',
                style: const TextStyle(
                    color: AppTheme.textMuted, fontSize: 10),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    return PopupMenuButton<String>(
      color: AppTheme.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.borderColor),
      ),
      icon: const Icon(Icons.more_vert, color: AppTheme.textMuted, size: 20),
      onSelected: (value) {
        switch (value) {
          case 'open':
            onOpen?.call();
            break;
          case 'share':
            onShare?.call();
            break;
          case 'delete':
            onDelete?.call();
            break;
        }
      },
      itemBuilder: (_) => [
        _menuItem('open', Icons.play_circle_outline, 'Open Video'),
        _menuItem('share', Icons.share_outlined, 'Share'),
        _menuItem('delete', Icons.delete_outline, 'Delete', isDestructive: true),
      ],
    );
  }

  PopupMenuItem<String> _menuItem(
    String value,
    IconData icon,
    String label, {
    bool isDestructive = false,
  }) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: isDestructive ? Colors.red[400] : AppTheme.textSecondary,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: isDestructive ? Colors.red[400] : AppTheme.textPrimary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbnailPlaceholder extends StatelessWidget {
  const _ThumbnailPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.bgSecondary,
      child: const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppTheme.accentPrimary,
          ),
        ),
      ),
    );
  }
}

class _ThumbnailFallback extends StatelessWidget {
  final DownloadItem item;
  const _ThumbnailFallback({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.bgSecondary,
      child: Center(
        child: Text(item.platformIcon, style: const TextStyle(fontSize: 28)),
      ),
    );
  }
}
