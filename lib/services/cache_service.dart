import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local disk cache (via SharedPreferences) so stamps, threads, photos and
/// signed URLs survive being offline. Network reads refresh the cache; failed
/// reads fall back to it.
class CacheService {
  static const _stampsKeyPrefix = 'cache.stamps.';
  static const _threadsKeyPrefix = 'cache.threads.';
  static const _photosKeyPrefix = 'cache.photos.';
  static const _signedUrlKeyPrefix = 'cache.signed_url.';
  static const _signedUrlMapKey = 'cache.signed_url_map';

  Future<void> writeStamps(String userId, List<Map<String, dynamic>> maps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_stampsKeyPrefix$userId', jsonEncode(maps));
  }

  Future<List<Map<String, dynamic>>> readStamps(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString('$_stampsKeyPrefix$userId'));
  }

  Future<void> clearStamps(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_stampsKeyPrefix$userId');
  }

  Future<void> writeThreads(String stampId, List<Map<String, dynamic>> maps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_threadsKeyPrefix$stampId', jsonEncode(maps));
  }

  Future<List<Map<String, dynamic>>> readThreads(String stampId) async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString('$_threadsKeyPrefix$stampId'));
  }

  Future<void> clearThreads(String stampId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_threadsKeyPrefix$stampId');
  }

  Future<void> writePhotos(String threadId, List<Map<String, dynamic>> maps) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_photosKeyPrefix$threadId', jsonEncode(maps));
  }

  Future<List<Map<String, dynamic>>> readPhotos(String threadId) async {
    final prefs = await SharedPreferences.getInstance();
    return _decodeList(prefs.getString('$_photosKeyPrefix$threadId'));
  }

  Future<void> clearPhotos(String threadId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_photosKeyPrefix$threadId');
  }

  Future<void> writeSignedUrl(String path, String url) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeStringMap(prefs.getString(_signedUrlMapKey));
    map[path] = url;
    await prefs.setString(_signedUrlMapKey, jsonEncode(map));
  }

  Future<String?> readSignedUrl(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeStringMap(prefs.getString(_signedUrlMapKey));
    return map[path];
  }

  /// Clears every cache entry. Called on logout.
  Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys().toList();
    for (final key in keys) {
      if (key.startsWith(_stampsKeyPrefix) ||
          key.startsWith(_threadsKeyPrefix) ||
          key.startsWith(_photosKeyPrefix) ||
          key.startsWith(_signedUrlKeyPrefix) ||
          key == _signedUrlMapKey) {
        await prefs.remove(key);
      }
    }
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Map<String, String> _decodeStringMap(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
    } catch (_) {
      return {};
    }
  }
}
