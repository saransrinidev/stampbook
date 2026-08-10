import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../models/friend.dart';
import '../models/friend_request.dart';
import '../models/stamp.dart';
import '../services/cache_service.dart';
import '../services/location_service.dart';

class StampController extends ChangeNotifier {
  StampController({
    LocationService? locationService,
    sb.SupabaseClient? client,
    CacheService? cacheService,
  })  : _locationService = locationService ?? LocationService(),
        _client = client,
        _cache = cacheService ?? CacheService();

  final LocationService _locationService;
  final sb.SupabaseClient? _client;
  final CacheService _cache;
  final List<Stamp> _stamps = [];
  final Map<String, String> _stampImageUrls = {};
  final Map<String, Uint8List> _stampImageBytes = {};
  bool _isCapturing = false;
  String? _userId;
  String? _stampImageError;

  sb.SupabaseClient get _db => _client ?? sb.Supabase.instance.client;

  List<Stamp> get stamps => List.unmodifiable(_stamps);
  bool get isCapturing => _isCapturing;

  /// Public storage URLs for regional stamp artwork, keyed by region name
  /// (e.g. "Maharashtra"). Loaded from the public `stamp_images` table.
  Map<String, String> get stampImageUrls => Map.unmodifiable(_stampImageUrls);

  /// Last error from loading regional stamp artwork, if any.
  String? get stampImageError => _stampImageError;

  /// Cached artwork bytes for a region, or null when not yet loaded.
  /// The bytes are fetched eagerly by [_loadStampImages] and the controller
  /// notifies listeners afterwards, so cards can render them synchronously.
  Uint8List? stampImageBytesOf(String? region) =>
      region == null ? null : _stampImageBytes[region];

  /// Case-insensitive lookup of the stamp artwork URL for a region.
  String? imageUrlForRegion(String? region) {
    if (region == null || region.isEmpty) {
      debugPrint('imageUrlForRegion: region is null/empty');
      return null;
    }
    final exact = _stampImageUrls[region];
    if (exact != null) return exact;
    final normalized = region.trim().toLowerCase();
    for (final entry in _stampImageUrls.entries) {
      if (entry.key.trim().toLowerCase() == normalized) return entry.value;
    }
    debugPrint(
      'imageUrlForRegion: NO MATCH for "$region". Map has: '
      '${_stampImageUrls.keys.toList()}',
    );
    return null;
  }

  Future<void> refresh() => loadForUser(_userId);

  Future<void> loadForUser(String? userId) async {
    _userId = userId;
    if (userId == null) {
      _stamps.clear();
      notifyListeners();
      return;
    }
    try {
      final data = await _db.rpc('list_stamps');
      final rows = data as List;
      final maps =
          rows.map((e) => Map<String, dynamic>.from(e)).toList();
      await _cache.writeStamps(userId, maps);
      _stamps
        ..clear()
        ..addAll(maps.map((e) => Stamp.fromMap(e)));
    } catch (error) {
      debugPrint('Could not load stamps: $error');
      final cached = await _cache.readStamps(userId);
      _stamps
        ..clear()
        ..addAll(cached.map((e) => Stamp.fromMap(e)));
    }
    await _loadStampImages();
    notifyListeners();
  }

  /// Loads the regional stamp artwork map (region → public storage URL) from
  /// the public `stamp_images` table, then eagerly downloads and caches the
  /// artwork bytes so cards can render them without `Image.network`. Failures
  /// keep the previous map and clear the byte cache.
  Future<void> _loadStampImages() async {
    _stampImageError = null;
    try {
      final data = await _db.from('stamp_images').select('region, storage_path');
      final map = <String, String>{};
      for (final row in (data as List? ?? const [])) {
        final entry = Map<String, dynamic>.from(row as Map);
        final region = entry['region']?.toString();
        final path = entry['storage_path']?.toString();
        if (region == null || region.isEmpty || path == null || path.isEmpty) {
          continue;
        }
        map[region] = _db.storage.from('stamp-images').getPublicUrl(path);
      }
      _stampImageUrls
        ..clear()
        ..addAll(map);
      _stampImageBytes.clear();
      debugPrint('Loaded ${map.length} regional stamp image(s): $map');
      for (final entry in map.entries) {
        final bytes = await _fetchBytes(entry.value);
        if (bytes != null) {
          _stampImageBytes[entry.key] = bytes;
          debugPrint(
            'Cached ${entry.key} artwork (${bytes.length} bytes)',
          );
        } else {
          debugPrint('Could not fetch artwork for ${entry.key}');
        }
      }
    } catch (error) {
      _stampImageError = error.toString();
      debugPrint('Could not load stamp images: $error');
    }
  }

  Future<Uint8List?> _fetchBytes(String url) async {
    try {
      final client = HttpClient();
      try {
        final req = await client.getUrl(Uri.parse(url));
        final res = await req.close();
        if (res.statusCode != 200) return null;
        final data = <int>[];
        await for (final chunk in res) {
          data.addAll(chunk);
        }
        return Uint8List.fromList(data);
      } finally {
        client.close();
      }
    } catch (error) {
      debugPrint('Could not fetch bytes for $url: $error');
      return null;
    }
  }

  /// Clears every cached entry. Called when the user signs out.
  Future<void> clearCache() => _cache.clearAll();

  /// Captures the current location. If the user already owns a stamp for that
  /// country, the existing stamp is returned (isRevisit = true) instead of
  /// creating a duplicate. Every capture adds a new thread to the stamp.
  ///
  /// Throws [AlreadyStampedTodayException] when the same country was already
  /// stamped earlier today.
  Future<({Stamp stamp, bool isRevisit})> captureStamp() async {
    _isCapturing = true;
    notifyListeners();
    try {
      final located = await _locationService.captureCurrentCountry();
      if (_userId == null) {
        throw StateError('Not signed in');
      }
      final existing = await _findStamp(located.country);
      if (existing != null) {
        final latestVisit = await _latestVisitDate(existing);
        if (latestVisit != null && _isSameDay(latestVisit, DateTime.now())) {
          throw AlreadyStampedTodayException(existing);
        }
        return (stamp: existing, isRevisit: true);
      }
      final persisted = await _persistStamp(located);
      _stamps.insert(0, persisted);
      final userId = _userId;
      if (userId != null) {
        await _cache.clearStamps(userId);
      }
      return (stamp: persisted, isRevisit: false);
    } finally {
      _isCapturing = false;
      notifyListeners();
    }
  }

  /// Most recent visit date for a stamp: its latest thread, or the stamp's
  /// creation date if no thread exists yet.
  Future<DateTime?> _latestVisitDate(Stamp stamp) async {
    final threads = await threadsFor(stamp);
    if (threads.isNotEmpty) return threads.first.capturedAt;
    return stamp.capturedAt;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Adds a thread (a memory entry for a visit) to the given stamp.
  Future<void> saveMemory(Stamp stamp, String memory) async {
    final index = _stamps.indexWhere((s) => s.id == stamp.id);
    if (index == -1) return;
    if (_userId != null && stamp.id != null) {
      await _db.rpc('add_thread', params: {
        'p_stamp_id': stamp.id,
        'p_memory': memory.trim(),
      });
      await _cache.clearThreads(stamp.id!);
    }
    _stamps[index] =
        _stamps[index].copyWith(threadCount: _stamps[index].threadCount + 1);
    notifyListeners();
  }

  Future<List<StampThread>> threadsFor(Stamp stamp) async {
    final id = stamp.id;
    if (id == null || _userId == null) return const [];
    try {
      final data = await _db.rpc('list_threads', params: {
        'p_stamp_id': id,
      });
      final rows = data as List;
      final maps =
          rows.map((e) => Map<String, dynamic>.from(e)).toList();
      await _cache.writeThreads(id, maps);
      return maps.map((e) => StampThread.fromMap(e)).toList();
    } catch (error) {
      debugPrint('Could not load threads: $error');
      final cached = await _cache.readThreads(id);
      return cached.map((e) => StampThread.fromMap(e)).toList();
    }
  }

  Future<void> updateThread(StampThread thread, String memory) async {
    if (_userId == null) return;
    await _db.rpc('update_thread', params: {
      'p_id': thread.id,
      'p_memory': memory.trim(),
    });
    await _cache.clearThreads(thread.stampId);
  }

  Future<void> deleteThread(StampThread thread, Stamp stamp) async {
    if (_userId == null) return;
    await _db.rpc('delete_thread', params: {
      'p_id': thread.id,
    });
    if (stamp.id != null) {
      await _cache.clearThreads(stamp.id!);
    }
    await _cache.clearPhotos(thread.id);
    final index = _stamps.indexWhere((s) => s.id == stamp.id);
    if (index != -1) {
      _stamps[index] =
          _stamps[index].copyWith(threadCount: _stamps[index].threadCount - 1);
    }
    notifyListeners();
  }

  Future<void> deleteStamp(Stamp stamp) async {
    final id = stamp.id;
    if (id != null && _userId != null) {
      await _db.rpc('delete_stamp', params: {
        'p_id': id,
      });
      await _cache.clearThreads(id);
      final userId = _userId;
      if (userId != null) {
        await _cache.clearStamps(userId);
      }    }
    _stamps.removeWhere((s) => s.id == id);
    notifyListeners();
  }

  static const _photoBucket = 'thread-photos';
  static const int maxPhotosPerThread = 3;

  static const _signedUrlLifetime = 3600;
  final Map<String, _SignedUrlEntry> _signedUrlCache = {};

  /// Authorized, expiring URL for a stored photo. URLs are cached in memory and
  /// on disk; the disk copy is a fallback so previously viewed photos can still
  /// be shown while offline (expired URLs are fine because the image bytes are
  /// cached by storage path). Returns null when no URL could be obtained.
  Future<String?> photoUrl(String storagePath) async {
    final cached = _signedUrlCache[storagePath];
    if (cached != null &&
        cached.url.isNotEmpty &&
        !cached.hasExpired) {
      return cached.url;
    }
    try {
      final url = await _db.storage
          .from(_photoBucket)
          .createSignedUrl(storagePath, _signedUrlLifetime);
      if (url.isEmpty) return null;
      _signedUrlCache[storagePath] = _SignedUrlEntry(url);
      await _cache.writeSignedUrl(storagePath, url);
      return url;
    } catch (error) {
      debugPrint('Could not create signed URL: $error');
      final saved = await _cache.readSignedUrl(storagePath);
      if (saved != null && saved.isNotEmpty) {
        _signedUrlCache[storagePath] = _SignedUrlEntry(saved);
        return saved;
      }
      return null;
    }
  }

  Future<List<ThreadPhoto>> photosFor(StampThread thread) async {
    if (_userId == null) return const [];
    try {
      final data = await _db.rpc('list_thread_photos', params: {
        'p_thread_id': thread.id,
      });
      final rows = data as List;
      final maps =
          rows.map((e) => Map<String, dynamic>.from(e)).toList();
      await _cache.writePhotos(thread.id, maps);
      return maps.map((e) => ThreadPhoto.fromMap(e)).toList();
    } catch (error) {
      debugPrint('Could not load photos: $error');
      final cached = await _cache.readPhotos(thread.id);
      return cached.map((e) => ThreadPhoto.fromMap(e)).toList();
    }
  }

  /// Every photo across every thread of a stamp, newest first. Used by the
  /// per-country photo grid on the stamp detail screen.
  Future<List<ThreadPhoto>> stampPhotos(Stamp stamp) async {
    final id = stamp.id;
    if (id == null || _userId == null) return const [];
    try {
      final data = await _db.rpc('list_stamp_photos', params: {
        'p_stamp_id': id,
      });
      final rows = data as List;
      final maps =
          rows.map((e) => Map<String, dynamic>.from(e)).toList();
      await _cache.writePhotos('stamp-$id', maps);
      return maps.map((e) => ThreadPhoto.fromMap(e)).toList();
    } catch (error) {
      debugPrint('Could not load stamp photos: $error');
      final cached = await _cache.readPhotos('stamp-$id');
      return cached.map((e) => ThreadPhoto.fromMap(e)).toList();
    }
  }

  /// Read-only threads for a friend's stamp. No local caching: friend data is
  /// always fetched fresh.
  Future<List<StampThread>> friendThreadsFor(Stamp stamp) async {
    final id = stamp.id;
    if (id == null || _userId == null) return const [];
    try {
      final data = await _db.rpc('friend_list_threads', params: {
        'p_stamp_id': id,
      });
      final rows = data as List;
      return rows
          .map((e) => StampThread.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      debugPrint('Could not load friend threads: $error');
      return const [];
    }
  }

  /// Read-only photos for a thread of a friend's stamp.
  Future<List<ThreadPhoto>> friendPhotosFor(StampThread thread) async {
    if (_userId == null) return const [];
    try {
      final data = await _db.rpc('friend_list_thread_photos', params: {
        'p_thread_id': thread.id,
      });
      final rows = data as List;
      return rows
          .map((e) => ThreadPhoto.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      debugPrint('Could not load friend photos: $error');
      return const [];
    }
  }

  /// Every photo across every thread of a friend's stamp, newest first.
  Future<List<ThreadPhoto>> friendStampPhotos(Stamp stamp) async {
    final id = stamp.id;
    if (id == null || _userId == null) return const [];
    try {
      final data = await _db.rpc('friend_list_stamp_photos', params: {
        'p_stamp_id': id,
      });
      final rows = data as List;
      return rows
          .map((e) => ThreadPhoto.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      debugPrint('Could not load friend stamp photos: $error');
      return const [];
    }
  }

  Future<void> addPhoto(StampThread thread, String filePath) async {    if (_userId == null) return;
    final file = await _readFile(filePath);
    final path = '${_userId!}/${thread.id}/${DateTime.now().millisecondsSinceEpoch}.jpg';
    await _db.storage.from(_photoBucket).uploadBinary(path, file);
    await _db.rpc('add_thread_photo', params: {
      'p_thread_id': thread.id,
      'p_storage_path': path,
    });
    await _cache.clearPhotos(thread.id);
  }

  Future<void> deletePhoto(ThreadPhoto photo) async {
    if (_userId == null) return;
    await _db.rpc('delete_thread_photo', params: {
      'p_id': photo.id,
    });
    try {
      await _db.storage.from(_photoBucket).remove([photo.storagePath]);
    } catch (error) {
      debugPrint('Could not delete storage file: $error');
    }
    await _cache.clearPhotos(photo.threadId);
  }

  Future<Uint8List> _readFile(String path) async {
    final file = File(path);
    return file.readAsBytes();
  }

  Future<List<Friend>> friendsFor() async {
    if (_userId == null) return const [];
    try {
      final data = await _db.rpc('list_friends');
      final rows = data as List;
      return rows
          .map((e) => Friend.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      debugPrint('Could not load friends: $error');
      return const [];
    }
  }

  Future<void> sendFriendRequest(String username) async {
    if (_userId == null) return;
    await _db.rpc('send_friend_request', params: {
      'p_username': username.trim(),
    });
  }

  Future<List<FriendRequest>> pendingFriendRequests() async {
    if (_userId == null) return const [];
    try {
      final data = await _db.rpc('list_friend_requests');
      final rows = data as List;
      return rows
          .map((e) => FriendRequest.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      debugPrint('Could not load friend requests: $error');
      return const [];
    }
  }

  Future<void> acceptFriendRequest(FriendRequest request) async {
    if (_userId == null) return;
    await _db.rpc('accept_friend_request', params: {
      'p_request_id': request.id,
    });
  }

  Future<void> declineFriendRequest(FriendRequest request) async {
    if (_userId == null) return;
    await _db.rpc('decline_friend_request', params: {
      'p_request_id': request.id,
    });
  }

  Future<Friend?> friendProfile(String friendId) async {
    if (_userId == null) return null;
    try {
      final data = await _db.rpc('friend_profile', params: {
        'p_friend_id': friendId,
      });
      if (data == null) return null;
      final map = Map<String, dynamic>.from(data);
      return Friend(
        id: map['friend_id']?.toString() ?? friendId,
        username: (map['username'] ?? '') as String,
        since: DateTime.tryParse(map['member_since']?.toString() ?? '') ??
            DateTime.now(),
      );
    } catch (error) {
      debugPrint('Could not load friend profile: $error');
      return null;
    }
  }

  Future<List<Stamp>> stampsForUser(String friendId) async {
    if (_userId == null) return const [];
    try {
      final data = await _db.rpc('friend_stamps', params: {
        'p_friend_id': friendId,
      });
      final rows = data as List;
      return rows
          .map((e) => Stamp.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (error) {
      debugPrint('Could not load friend stamps: $error');
      return const [];
    }
  }

  Future<void> removeFriend(Friend friend) async {
    if (_userId == null) return;
    await _db.rpc('remove_friend', params: {
      'p_friend_id': friend.id,
    });
  }

  Future<Stamp?> _findStamp(String country) async {
    final data = await _db.rpc('find_stamp', params: {
      'p_country': country,
    });
    if (data == null) return null;
    final map = Map<String, dynamic>.from(data);
    if (map['id'] == null || (map['id'].toString().isEmpty)) {
      return null;
    }
    return Stamp.fromMap(map);
  }

  Future<Stamp> _persistStamp(Stamp stamp) async {
    final data = await _db.rpc('add_stamp', params: {
      'p_country': stamp.country,
      'p_city': stamp.city,
      'p_region': stamp.region,
      'p_country_code': stamp.countryCode,
      'p_latitude': stamp.latitude,
      'p_longitude': stamp.longitude,
    });
    return Stamp.fromMap(Map<String, dynamic>.from(data));
  }
}

class AlreadyStampedTodayException implements Exception {
  const AlreadyStampedTodayException(this.stamp);

  final Stamp stamp;
}

class _SignedUrlEntry {
  _SignedUrlEntry(String url)
      : url = url,
        expiresAt = DateTime.now().add(const Duration(seconds: _ttlSeconds));

  static const _ttlSeconds = 3600;

  final String url;
  final DateTime expiresAt;

  bool get hasExpired => DateTime.now().isAfter(expiresAt);
}
