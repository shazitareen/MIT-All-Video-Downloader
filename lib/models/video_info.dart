/// Normalised video metadata returned by the API.
class VideoInfo {
  final String title;
  final String? thumbnailUrl;
  final String platform;
  final List<VideoQuality> qualities;
  final String? duration;
  final String? author;

  VideoInfo({
    required this.title,
    this.thumbnailUrl,
    required this.platform,
    required this.qualities,
    this.duration,
    this.author,
  });

  bool get hasQualities => qualities.isNotEmpty;

  /// Parses the "Download All In One!" API response.
  ///
  /// The API can return data in several shapes depending on the platform.
  /// This factory handles all known variants:
  ///
  ///  Shape 1 – medias array (TikTok, Instagram, most platforms):
  ///    { "medias": [{ "url": "...", "quality": "HD", "extension": "mp4", "formattedSize": "..." }] }
  ///
  ///  Shape 2 – direct url field:
  ///    { "url": "...", "title": "...", "thumbnail": "..." }
  ///
  ///  Shape 3 – download_url field:
  ///    { "download_url": "...", "title": "..." }
  ///
  ///  Shape 4 – nested result object:
  ///    { "result": { "url": "...", "urls": [...], "title": "..." } }
  ///
  ///  Shape 5 – links array (some platforms):
  ///    { "links": [{ "link": "...", "quality": "..." }] }
  factory VideoInfo.fromApiResponse(
      Map<String, dynamic> json, String platform) {
    final qualities = <VideoQuality>[];

    // ── Shape 1: medias array ─────────────────────────────────────────────
    if (json['medias'] != null) {
      for (final media in (json['medias'] as List)) {
        final url = media['url']?.toString();
        if (url != null && url.isNotEmpty) {
          qualities.add(VideoQuality(
            label: _normaliseQualityLabel(media['quality']?.toString()),
            url: url,
            extension: media['extension']?.toString() ?? 'mp4',
            formattedSize: media['formattedSize']?.toString() ?? '',
          ));
        }
      }
    }

    // ── Shape 5: links array ──────────────────────────────────────────────
    if (json['links'] != null) {
      for (final link in (json['links'] as List)) {
        final url =
            link['link']?.toString() ?? link['url']?.toString();
        if (url != null && url.isNotEmpty) {
          qualities.add(VideoQuality(
            label: _normaliseQualityLabel(link['quality']?.toString()),
            url: url,
            extension: link['extension']?.toString() ?? 'mp4',
            formattedSize: link['size']?.toString() ?? '',
          ));
        }
      }
    }

    // ── Shape 4: nested result object ─────────────────────────────────────
    if (json['result'] != null) {
      final result = json['result'] as Map<String, dynamic>;

      if (result['medias'] != null) {
        for (final media in (result['medias'] as List)) {
          final url = media['url']?.toString();
          if (url != null && url.isNotEmpty) {
            qualities.add(VideoQuality(
              label: _normaliseQualityLabel(media['quality']?.toString()),
              url: url,
              extension: media['extension']?.toString() ?? 'mp4',
              formattedSize: media['formattedSize']?.toString() ?? '',
            ));
          }
        }
      }

      final resultUrl = result['url']?.toString();
      if (resultUrl != null && resultUrl.isNotEmpty && qualities.isEmpty) {
        qualities.add(VideoQuality(
          label: 'HD',
          url: resultUrl,
          extension: 'mp4',
          formattedSize: '',
        ));
      }

      if (result['urls'] != null) {
        int idx = 1;
        for (final u in (result['urls'] as List)) {
          final url = u.toString();
          if (url.isNotEmpty) {
            qualities.add(VideoQuality(
              label: 'Quality $idx',
              url: url,
              extension: 'mp4',
              formattedSize: '',
            ));
            idx++;
          }
        }
      }
    }

    // ── Shape 2: direct url field ─────────────────────────────────────────
    final directUrl = json['url']?.toString();
    if (directUrl != null && directUrl.isNotEmpty && qualities.isEmpty) {
      qualities.add(VideoQuality(
        label: 'HD',
        url: directUrl,
        extension: 'mp4',
        formattedSize: '',
      ));
    }

    // ── Shape 3: download_url field ───────────────────────────────────────
    final downloadUrl = json['download_url']?.toString();
    if (downloadUrl != null && downloadUrl.isNotEmpty && qualities.isEmpty) {
      qualities.add(VideoQuality(
        label: 'HD',
        url: downloadUrl,
        extension: 'mp4',
        formattedSize: '',
      ));
    }

    // De-duplicate by URL (API sometimes returns the same link twice)
    final seen = <String>{};
    final unique = qualities.where((q) => seen.add(q.url)).toList();

    // Resolve title, thumbnail, author from multiple possible keys
    final title = _resolveString(json, [
          'title',
          'caption',
          'description',
        ]) ??
        _resolveString(json['result'] as Map<String, dynamic>?, ['title']) ??
        'Video from $platform';

    final thumbnail = _resolveString(json, [
          'thumbnail',
          'thumb',
          'cover',
          'thumbnailUrl',
        ]) ??
        _resolveString(
            json['result'] as Map<String, dynamic>?, ['thumbnail', 'thumb']);

    final author = _resolveString(json, [
      'author',
      'uploader',
      'username',
      'creator',
    ]);

    final duration = json['duration']?.toString() ??
        (json['result'] as Map<String, dynamic>?)?['duration']?.toString();

    return VideoInfo(
      title: title.trim().isEmpty ? 'Video from $platform' : title.trim(),
      thumbnailUrl: thumbnail,
      platform: platform,
      qualities: unique,
      duration: duration,
      author: author,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

  static String _normaliseQualityLabel(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'HD';
    // Common patterns returned by the API: "hd", "sd", "720", "1080", "audio"
    final lower = raw.toLowerCase().trim();
    if (lower == 'hd' || lower == '720p' || lower == '720') return 'HD 720p';
    if (lower == '1080p' || lower == '1080') return 'Full HD 1080p';
    if (lower == '480p' || lower == '480') return 'SD 480p';
    if (lower == 'sd' || lower == '360p' || lower == '360') return 'SD 360p';
    if (lower.contains('audio') || lower.contains('mp3')) return 'Audio Only';
    // Capitalise whatever the API sends back
    return raw.trim();
  }

  static String? _resolveString(
      Map<String, dynamic>? map, List<String> keys) {
    if (map == null) return null;
    for (final key in keys) {
      final val = map[key];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return null;
  }
}

class VideoQuality {
  final String label;
  final String url;
  final String extension;
  final String formattedSize;

  VideoQuality({
    required this.label,
    required this.url,
    required this.extension,
    required this.formattedSize,
  });
}
