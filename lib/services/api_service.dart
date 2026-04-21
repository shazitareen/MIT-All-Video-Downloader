import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/video_info.dart';

/// "Download All In One!" by uzapishop on RapidAPI
/// Supports: TikTok, Instagram, Facebook, Twitter/X, Vimeo,
///           Pinterest, Reddit, Dailymotion, Snapchat, Bilibili,
///           LinkedIn, SoundCloud, Spotify, and 50+ more platforms.
///           (YouTube is NOT supported)
///
/// Endpoints used:
///   GET /UserInfo  – subscription / quota info
///   GET /get-info  – download links for a given URL
class ApiService {
  static const String _rapidApiKey =
      'YOUR_API_KEY_HERE';
  static const String _rapidApiHost =
      'auto-download-all-in-one.p.rapidapi.com';
  static const String _baseUrl =
      'https://auto-download-all-in-one.p.rapidapi.com';

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'X-RapidAPI-Key': _rapidApiKey,
        'X-RapidAPI-Host': _rapidApiHost,
      };

  /// Fetches downloadable media for [url].
  /// Retries up to 3 times if the response indicates no video or transient error.
  Future<VideoInfo> getVideoInfo(String url, String platform) async {
    // Safety Filter: Explicitly block YouTube URLs
    final lowerUrl = url.toLowerCase();
    if (lowerUrl.contains('youtube.com') || lowerUrl.contains('youtu.be')) {
      throw ApiException('Download from YouTube is not supported due to policy restrictions.');
    }

    int retryCount = 0;
    const int maxRetries = 3;

    while (retryCount < maxRetries) {
      try {
        final uri = Uri.parse('$_baseUrl/v1/social/autolink');
        final response = await http
            .post(uri, headers: _headers, body: jsonEncode({"url": url}))
            .timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          if (response.body.trim().isEmpty) {
            throw ApiException('API returned an empty response.');
          }
          final json = jsonDecode(response.body);
          if (json is! Map<String, dynamic>) {
            throw ApiException('API returned unexpected format.');
          }

          // Check if the API response itself indicates failure (if applicable)
          // Some APIs return 200 but have an 'error' or 'message' field saying "no video"
          if (json['error'] == true || (json['message']?.toString().toLowerCase().contains('no video') ?? false)) {
             if (retryCount < maxRetries - 1) {
                retryCount++;
                await Future.delayed(Duration(seconds: 1 + retryCount));
                continue;
             }
          }

          final info = VideoInfo.fromApiResponse(json, platform);
          
          // If the converted info has no qualities, retry
          if (!info.hasQualities && retryCount < maxRetries - 1) {
            retryCount++;
            await Future.delayed(Duration(seconds: 1 + retryCount));
            continue;
          }
          
          return info;
        } else if (response.statusCode == 429) {
          throw ApiException('Rate limit reached.', code: 429);
        } else if (response.statusCode >= 500 && retryCount < maxRetries - 1) {
          // Server error, try again
          retryCount++;
          await Future.delayed(const Duration(seconds: 2));
          continue;
        } else {
          throw ApiException('Server error (${response.statusCode}).', code: response.statusCode);
        }
      } catch (e) {
        if (retryCount < maxRetries - 1 && (e is http.ClientException || e.toString().contains('TimeoutException'))) {
          retryCount++;
          await Future.delayed(const Duration(seconds: 1));
          continue;
        }
        rethrow;
      }
    }
    throw ApiException('Failed to retrieve video info after multiple attempts.');
  }

  /// Calls /UserInfo to verify the API key is active and returns quota details.
  Future<({bool ok, String info})> testConnection() async {
    try {
      final uri = Uri.parse('$_baseUrl/UserInfo');
      final response = await http
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        try {
          final json = jsonDecode(response.body) as Map<String, dynamic>;
          final plan = json['plan']?.toString() ??
              json['subscription']?.toString() ??
              'Active';
          final remaining = json['remaining']?.toString() ??
              json['requestsRemaining']?.toString();
          final info =
              remaining != null ? '$plan · $remaining requests left' : plan;
          return (ok: true, info: info);
        } catch (_) {
          return (ok: true, info: 'Connected');
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        return (ok: false, info: 'Invalid API Key');
      } else {
        return (ok: false, info: 'HTTP ${response.statusCode}');
      }
    } catch (e) {
      return (ok: false, info: e.toString());
    }
  }
}

class ApiException implements Exception {
  final String message;
  final int? code;

  ApiException(this.message, {this.code});

  @override
  String toString() => message;
}
