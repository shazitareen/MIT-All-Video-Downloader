import 'package:flutter/material.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/download_item.dart';
import '../services/download_service.dart';
import '../utils/app_theme.dart';
import '../widgets/download_card.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final DownloadService _downloadService = DownloadService();
  List<DownloadItem> _items = [];
  bool _isLoading = true;
  String _filter = 'All';

  final List<String> _filters = [
    'All',
    'TikTok',
    'Instagram',
    'Facebook',
    'Twitter',
  ];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final items = await _downloadService.getHistory();
    setState(() {
      _items = items;
      _isLoading = false;
    });
  }

  List<DownloadItem> get _filteredItems {
    if (_filter == 'All') return _items;
    return _items
        .where((i) => i.platform.toLowerCase() == _filter.toLowerCase())
        .toList();
  }

  Future<void> _openVideo(DownloadItem item) async {
    if (item.filePath == null) {
      _showError('File path not found');
      return;
    }
    final exists = await _downloadService.fileExists(item);
    if (!exists) {
      _showError('File no longer exists');
      return;
    }
    await OpenFile.open(item.filePath!);
  }

  Future<void> _shareVideo(DownloadItem item) async {
    if (item.filePath == null) return;
    await Share.shareXFiles(
      [XFile(item.filePath!)],
      text: 'Downloaded with Video Downloader Hub',
    );
  }

  Future<void> _deleteItem(DownloadItem item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Video',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
          'This will delete the video file permanently.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _downloadService.deleteItem(item);
      _loadHistory();
    }
  }

  Future<void> _clearAll() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear All Downloads',
            style: TextStyle(color: AppTheme.textPrimary)),
        content: const Text(
          'This will permanently delete all downloaded videos.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All',
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _downloadService.clearHistory();
      _loadHistory();
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: Colors.red[700],
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      appBar: AppBar(
        backgroundColor: AppTheme.bgPrimary,
        title: const Text('Download History'),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined,
                  color: AppTheme.textSecondary),
              onPressed: _clearAll,
              tooltip: 'Clear all',
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: AppTheme.textSecondary),
            onPressed: _loadHistory,
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          if (_items.isNotEmpty) _buildFilterRow(),
          // Content
          Expanded(
            child: _isLoading
                ? _buildLoading()
                : _filteredItems.isEmpty
                    ? _buildEmptyState()
                    : _buildList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow() {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final f = _filters[i];
          final isSelected = _filter == f;
          return GestureDetector(
            onTap: () => setState(() => _filter = f),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppTheme.accentPrimary
                    : AppTheme.bgCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? AppTheme.accentPrimary
                      : AppTheme.borderColor,
                ),
              ),
              child: Text(
                f,
                style: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : AppTheme.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(color: AppTheme.accentPrimary),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('📂', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          const Text(
            'No downloads yet',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _filter == 'All'
                ? 'Videos you download will appear here'
                : 'No $_filter videos downloaded',
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 14),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.9, 0.9));
  }

  Widget _buildList() {
    // Stats bar
    return Column(
      children: [
        _buildStatsBar(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            itemCount: _filteredItems.length,
            itemBuilder: (_, i) {
              final item = _filteredItems[i];
              return DownloadCard(
                item: item,
                onOpen: () => _openVideo(item),
                onDelete: () => _deleteItem(item),
                onShare: () => _shareVideo(item),
              )
                  .animate(delay: (i * 50).ms)
                  .fadeIn(duration: 300.ms)
                  .slideX(begin: -0.05);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStatsBar() {
    final totalSize = _filteredItems.fold<int>(
        0, (sum, item) => sum + item.fileSizeBytes);
    final sizeStr = totalSize > 1024 * 1024
        ? '${(totalSize / (1024 * 1024)).toStringAsFixed(1)} MB'
        : totalSize > 1024
            ? '${(totalSize / 1024).toStringAsFixed(1)} KB'
            : '$totalSize B';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          _statChip('${_filteredItems.length}', 'Videos'),
          const SizedBox(width: 20),
          _statChip(sizeStr, 'Total Size'),
        ],
      ),
    );
  }

  Widget _statChip(String value, String label) {
    return Row(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppTheme.accentPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
              color: AppTheme.textMuted, fontSize: 12),
        ),
      ],
    );
  }
}
