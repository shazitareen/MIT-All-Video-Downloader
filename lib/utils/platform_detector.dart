class PlatformDetector {
  static PlatformInfo detect(String url) {
    url = url.toLowerCase().trim();

    if (url.contains('tiktok.com') || url.contains('vm.tiktok')) {
      return const PlatformInfo(
        name: 'TikTok',
        key: 'tiktok',
        icon: '🎵',
        color: 0xFFFF0050,
      );
    } else if (url.contains('instagram.com') || url.contains('instagr.am')) {
      return const PlatformInfo(
        name: 'Instagram',
        key: 'instagram',
        icon: '📸',
        color: 0xFFE1306C,
      );
    } else if (url.contains('facebook.com') || url.contains('fb.watch') || url.contains('fb.com')) {
      return const PlatformInfo(
        name: 'Facebook',
        key: 'facebook',
        icon: '👥',
        color: 0xFF1877F2,
      );
    } else if (url.contains('twitter.com') || url.contains('x.com') || url.contains('t.co')) {
      return const PlatformInfo(
        name: 'Twitter / X',
        key: 'twitter',
        icon: '🐦',
        color: 0xFF1DA1F2,
      );
    } else if (url.contains('vimeo.com')) {
      return const PlatformInfo(
        name: 'Vimeo',
        key: 'vimeo',
        icon: '🎬',
        color: 0xFF1AB7EA,
      );
    } else if (url.contains('dailymotion.com') || url.contains('dai.ly')) {
      return const PlatformInfo(
        name: 'Dailymotion',
        key: 'dailymotion',
        icon: '📹',
        color: 0xFF0066DC,
      );
    } else if (url.contains('pinterest.com') || url.contains('pin.it')) {
      return const PlatformInfo(
        name: 'Pinterest',
        key: 'pinterest',
        icon: '📌',
        color: 0xFFE60023,
      );
    } else if (url.contains('reddit.com') || url.contains('redd.it')) {
      return const PlatformInfo(
        name: 'Reddit',
        key: 'reddit',
        icon: '🤖',
        color: 0xFFFF4500,
      );
    } else if (url.isNotEmpty &&
        (url.startsWith('http://') || url.startsWith('https://'))) {
      return const PlatformInfo(
        name: 'Unknown',
        key: 'unknown',
        icon: '🌐',
        color: 0xFF6C63FF,
      );
    }

    return const PlatformInfo(
      name: 'Paste a link',
      key: '',
      icon: '🔗',
      color: 0xFF4A5568,
    );
  }

  static bool isValidUrl(String url) {
    url = url.trim();
    return url.startsWith('http://') || url.startsWith('https://');
  }

  static bool isSupportedPlatform(String url) {
    final platform = detect(url);
    return platform.key.isNotEmpty && platform.key != 'unknown';
  }
}

class PlatformInfo {
  final String name;
  final String key;
  final String icon;
  final int color;

  const PlatformInfo({
    required this.name,
    required this.key,
    required this.icon,
    required this.color,
  });
}
