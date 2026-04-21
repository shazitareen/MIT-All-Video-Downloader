import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../models/video_info.dart';
import '../services/api_service.dart';
import '../services/download_service.dart';
import '../utils/app_theme.dart';
import '../utils/platform_detector.dart';
import '../widgets/glass_card.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final TextEditingController _urlController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ApiService _apiService = ApiService();
  final DownloadService _downloadService = DownloadService();
  late StreamSubscription _intentDataStreamSubscription;

  PlatformInfo _detectedPlatform =
      const PlatformInfo(name: '', key: '', icon: '🔗', color: 0xFF4A5568);

  // State
  AppState _appState = AppState.idle;
  VideoInfo? _videoInfo;
  String? _errorMessage;
  double _downloadProgress = 0;
  String? _downloadingQuality;

  @override
  void initState() {
    super.initState();
    _urlController.addListener(_onUrlChanged);

    // Listen for shared text while the app is running
    _intentDataStreamSubscription =
        ReceiveSharingIntent.instance.getMediaStream().listen((List<SharedMediaFile> value) {
      if (value.isNotEmpty && value.first.path.isNotEmpty) {
        _handleSharedUrl(value.first.path);
      }
    }, onError: (err) {
      // Handle error (logging can be added here)
    });

    // Handle shared text when the app is opened from a cold start
    ReceiveSharingIntent.instance.getInitialMedia().then((List<SharedMediaFile> value) {
      if (value.isNotEmpty && value.first.path.isNotEmpty) {
        _handleSharedUrl(value.first.path);
      }
    });
  }

  void _handleSharedUrl(String value) {
    // Extract URL if multiple pieces of text are shared
    final urlMatch = RegExp(r'https?://[^\s]+').firstMatch(value);
    if (urlMatch != null) {
      final url = urlMatch.group(0)!;
      _urlController.text = url;
      _fetchVideoInfo(autoDownload: true);
    }
  }

  @override
  void dispose() {
    _intentDataStreamSubscription.cancel();
    _urlController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onUrlChanged() {
    final url = _urlController.text.trim();
    final detected = PlatformDetector.detect(url);
    if (detected.key != _detectedPlatform.key) {
      setState(() => _detectedPlatform = detected);
    }
    // Reset state if URL is cleared
    if (url.isEmpty && _appState != AppState.idle) {
      setState(() {
        _appState = AppState.idle;
        _videoInfo = null;
        _errorMessage = null;
      });
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) {
      _urlController.text = data!.text!.trim();
    }
  }

  Future<void> _fetchVideoInfo({bool autoDownload = false}) async {
    final url = _urlController.text.trim();

    if (!PlatformDetector.isValidUrl(url)) {
      setState(() {
        _errorMessage = 'Please enter a valid video URL';
        _appState = AppState.error;
      });
      return;
    }

    // Check internet connectivity before hitting the API
    final connectivity = await Connectivity().checkConnectivity();
    if (connectivity.contains(ConnectivityResult.none) ||
        connectivity.isEmpty) {
      setState(() {
        _errorMessage = 'No internet connection. Please check your network.';
        _appState = AppState.error;
      });
      return;
    }

    if (!mounted) return;
    FocusScope.of(context).unfocus();

    setState(() {
      _appState = AppState.fetching;
      _errorMessage = null;
      _videoInfo = null;
    });

    try {
      final info = await _apiService.getVideoInfo(url, _detectedPlatform.name);
      if (!info.hasQualities) {
        setState(() {
          _errorMessage =
              'No downloadable video found. The link may be private or unsupported.';
          _appState = AppState.error;
        });
        return;
      }
      setState(() {
        _videoInfo = info;
        _appState = AppState.ready;
      });

      // Auto-start download for the highest quality if flag is set
      if (autoDownload && info.hasQualities) {
        // Assume the first quality is the highest (per ApiService/VideoInfo logic)
        _startDownload(info.qualities.first);
      }
    } on ApiException catch (e) {
      setState(() {
        _errorMessage = e.message;
        _appState = AppState.error;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Something went wrong. Please try again.';
        _appState = AppState.error;
      });
    }
  }

  Future<void> _startDownload(VideoQuality quality) async {
    if (_videoInfo == null) return;

    setState(() {
      _appState = AppState.downloading;
      _downloadProgress = 0;
      _downloadingQuality = quality.label;
    });

    try {
      await _downloadService.downloadVideo(
        downloadUrl: quality.url,
        originalUrl: _urlController.text.trim(),
        platform: _detectedPlatform.name,
        title: _videoInfo!.title,
        thumbnailUrl: _videoInfo!.thumbnailUrl,
        quality: quality.label,
        onProgress: (progress) {
          // progress == -1 means indeterminate (no Content-Length header)
          setState(() => _downloadProgress = progress < 0 ? -1 : progress);
        },
      );

      setState(() => _appState = AppState.done);
      _showSuccessSnackBar();
    } on DownloadException catch (e) {
      setState(() {
        _errorMessage = e.message;
        _appState = AppState.error;
      });
    }
  }

  void _showSuccessSnackBar() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.accentGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white),
            SizedBox(width: 10),
            Text(
              'Video saved to Downloads!',
              style:
                  TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  void _resetState() {
    setState(() {
      _appState = AppState.idle;
      _videoInfo = null;
      _errorMessage = null;
      _downloadProgress = 0;
      _urlController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bgPrimary,
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            child: CustomScrollView(
              slivers: [
                _buildAppBar(),
                SliverPadding(
                  padding: const EdgeInsets.all(20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      _buildHero(),
                      const SizedBox(height: 28),
                      _buildUrlInput(),
                      const SizedBox(height: 16),
                      _buildActionArea(),
                      const SizedBox(height: 24),
                      if (_appState == AppState.ready && _videoInfo != null)
                        _buildAutoStartIndicator()
                            .animate()
                            .fadeIn(duration: 400.ms)
                            .slideY(begin: 0.1),
                      if (_appState == AppState.downloading)
                        _buildDownloadProgress()
                            .animate()
                            .fadeIn(duration: 300.ms),
                      if (_appState == AppState.done)
                        _buildDoneCard().animate().fadeIn().scale(),
                      if (_appState == AppState.error)
                        _buildErrorCard().animate().fadeIn().slideY(begin: 0.1),
                      const SizedBox(height: 24),
                      // _buildSupportedPlatforms() removed per user request
                      const SizedBox(height: 40),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground() {
    return Stack(
      children: [
        // Orb 1
        Positioned(
          top: -100,
          right: -80,
          child: Container(
            width: 300,
            height: 300,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.accentPrimary.withValues(alpha: 0.15),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
        // Orb 2
        Positioned(
          bottom: 200,
          left: -60,
          child: Container(
            width: 200,
            height: 200,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppTheme.accentSecondary.withValues(alpha: 0.12),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAppBar() {
    return SliverAppBar(
      backgroundColor: Colors.transparent,
      floating: true,
      expandedHeight: 0,
      leading: Padding(
        padding: const EdgeInsets.all(12),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.accentPrimary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Center(
            child: Text('⬇', style: TextStyle(fontSize: 18)),
          ),
        ),
      ),
      title: const Text(
        'HD Video Saver and Downloader',
        style: TextStyle(
          color: AppTheme.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline, color: AppTheme.textSecondary),
          onPressed: _showAboutDialog,
        ),
      ],
    );
  }

  Widget _buildHero() {
    return Column(
      children: [
        // Tagline
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: AppTheme.accentPrimary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.accentPrimary.withValues(alpha: 0.3)),
          ),
          child: const Text(
            '✨ Save videos for offline viewing',
            style: TextStyle(
              color: AppTheme.accentPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(height: 14),
        const Text(
          'Download Any\nSocial Video',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 32,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Paste a link from any social platform\nand save it in HD quality.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            height: 1.6,
          ),
        ),
      ],
    )
        .animate()
        .fadeIn(duration: 600.ms, delay: 100.ms)
        .slideY(begin: -0.1, duration: 600.ms);
  }

  Widget _buildUrlInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _focusNode.hasFocus
                  ? AppTheme.accentPrimary
                  : AppTheme.borderColor,
              width: 1.5,
            ),
            color: AppTheme.bgCard,
          ),
          child: Row(
            children: [
              // Platform icon
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 50,
                height: 56,
                child: Center(
                  child: Text(
                    _detectedPlatform.icon,
                    style: const TextStyle(fontSize: 22),
                  ),
                ),
              ),
              // Text field
              Expanded(
                child: TextField(
                  controller: _urlController,
                  focusNode: _focusNode,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Paste video URL here...',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 18),
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onSubmitted: (_) => _fetchVideoInfo(),
                ),
              ),
              // Paste button
              TextButton(
                onPressed: _pasteFromClipboard,
                child: const Text(
                  'Paste',
                  style: TextStyle(
                    color: AppTheme.accentPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              // Clear button
              if (_urlController.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                    icon: const Icon(Icons.cancel_rounded,
                        color: AppTheme.textMuted, size: 22),
                    onPressed: _resetState,
                    tooltip: 'Clear text',
                  ),
                ),
            ],
          ),
        ),
        // Platform detection indicator
        if (_detectedPlatform.key.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8, left: 4),
            child: Row(
              children: [
                const Icon(Icons.check_circle,
                    size: 14, color: AppTheme.accentGreen),
                const SizedBox(width: 5),
                Text(
                  '${_detectedPlatform.name} link detected',
                  style: const TextStyle(
                    color: AppTheme.accentGreen,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1);
  }

  Widget _buildActionArea() {
    return GradientButton(
      label: _appState == AppState.fetching ? 'Fetching info...' : 'Get Video',
      icon: Icons.download_rounded,
      isLoading: _appState == AppState.fetching,
      onPressed: _appState == AppState.fetching ? null : _fetchVideoInfo,
      colors: const [AppTheme.accentPrimary, AppTheme.accentSecondary],
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1);
  }

  Widget _buildAutoStartIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on_rounded, color: AppTheme.accentPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Best Quality Found!',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _videoInfo?.title ?? 'Video information ready',
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Download Now',
            icon: Icons.download_done_rounded,
            onPressed: () => _startDownload(_videoInfo!.qualities.first),
            colors: const [AppTheme.accentPrimary, AppTheme.accentSecondary],
          ),
        ],
      ),
    );
  }

  // _buildVideoInfoCard replaced by _buildAutoStartIndicator

  Widget _buildDownloadProgress() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.accentPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Downloading $_downloadingQuality...',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _downloadProgress < 0
                    ? '...'
                    : '${(_downloadProgress * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  color: AppTheme.accentPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _downloadProgress < 0
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: const LinearProgressIndicator(
                    minHeight: 6,
                    backgroundColor: AppTheme.borderColor,
                    valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.accentPrimary),
                  ),
                )
              : LinearPercentIndicator(
                  lineHeight: 6,
                  percent: _downloadProgress.clamp(0.0, 1.0),
                  backgroundColor: AppTheme.borderColor,
                  linearGradient: const LinearGradient(
                    colors: [AppTheme.accentPrimary, AppTheme.accentSecondary],
                  ),
                  barRadius: const Radius.circular(10),
                  padding: EdgeInsets.zero,
                ),
        ],
      ),
    );
  }

  Widget _buildDoneCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.accentGreen.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.accentGreen.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Text('✅', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 10),
          const Text(
            'Download Complete!',
            style: TextStyle(
              color: AppTheme.accentGreen,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Video saved to Downloads folder',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Download Another',
            icon: Icons.add,
            onPressed: _resetState,
            colors: [
              AppTheme.accentGreen.withValues(alpha: 0.8),
              AppTheme.accentGreen
            ],
            height: 44,
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _errorMessage ?? 'Something went wrong',
              style:
                  const TextStyle(color: Colors.red, fontSize: 13, height: 1.4),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.red, size: 18),
            onPressed: _fetchVideoInfo,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  // _buildSupportedPlatforms removed

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title:
            const Text('About HD Video Saver and Downloader', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.bold)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Social Video Saver lets you save videos from social media for offline viewing. It is fast, secure, and preserves HD quality.',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
            ),
            SizedBox(height: 16),
            Text(
              'Supported Platforms:',
              style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600, fontSize: 14),
            ),
            SizedBox(height: 8),
            Text(
              '• TikTok\n• Instagram\n• Facebook\n• Twitter (X)\n• LinkedIn\n• Pinterest\n• Vimeo\n• And more...',
              style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
            ),
            SizedBox(height: 16),
            Text(
              'Note: This app does not support downloading videos from YouTube due to policy restrictions.',
              style: TextStyle(color: AppTheme.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK',
                style: TextStyle(color: AppTheme.accentPrimary)),
          ),
        ],
      ),
    );
  }
}

enum AppState { idle, fetching, ready, downloading, done, error }
