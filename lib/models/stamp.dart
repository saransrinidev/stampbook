class Stamp {
  const Stamp({
    required this.country,
    required this.capturedAt,
    this.id,
    this.city,
    this.region,
    this.countryCode,
    this.latitude,
    this.longitude,
    this.memory = '',
    this.threadCount = 0,
  });

  final String? id;
  final String country;
  final String? city;
  final DateTime capturedAt;
  final String? region;
  final String? countryCode;
  final double? latitude;
  final double? longitude;
  final String memory;
  final int threadCount;

  String get locationName => city == null ? country : '$city, $country';

  Stamp copyWith({String? memory, int? threadCount}) => Stamp(
        id: id,
        country: country,
        city: city,
        capturedAt: capturedAt,
        region: region,
        countryCode: countryCode,
        latitude: latitude,
        longitude: longitude,
        memory: memory ?? this.memory,
        threadCount: threadCount ?? this.threadCount,
      );

  factory Stamp.fromMap(Map<String, dynamic> map) => Stamp(
        id: map['id']?.toString(),
        country: (map['country'] ?? '') as String,
        city: map['city']?.toString(),
        region: map['region']?.toString(),
        countryCode: map['country_code']?.toString(),
        latitude: (map['latitude'] as num?)?.toDouble(),
        longitude: (map['longitude'] as num?)?.toDouble(),
        memory: (map['memory'] ?? '') as String,
        threadCount: (map['thread_count'] as num?)?.toInt() ?? 0,
        capturedAt:
            DateTime.tryParse(map['created_at']?.toString() ?? '') ??
                DateTime.now(),
      );
}

class StampThread {
  const StampThread({
    required this.id,
    required this.stampId,
    required this.memory,
    required this.capturedAt,
  });

  final String id;
  final String stampId;
  final String memory;
  final DateTime capturedAt;

  factory StampThread.fromMap(Map<String, dynamic> map) => StampThread(
        id: map['id']?.toString() ?? '',
        stampId: map['stamp_id']?.toString() ?? '',
        memory: (map['memory'] ?? '') as String,
        capturedAt:
            DateTime.tryParse(map['created_at']?.toString() ?? '') ??
                DateTime.now(),
      );
}

class ThreadPhoto {
  const ThreadPhoto({
    required this.id,
    required this.threadId,
    required this.storagePath,
    required this.capturedAt,
  });

  final String id;
  final String threadId;
  final String storagePath;
  final DateTime capturedAt;

  factory ThreadPhoto.fromMap(Map<String, dynamic> map) => ThreadPhoto(
        id: map['id']?.toString() ?? '',
        threadId: map['thread_id']?.toString() ?? '',
        storagePath: (map['storage_path'] ?? '') as String,
        capturedAt:
            DateTime.tryParse(map['created_at']?.toString() ?? '') ??
                DateTime.now(),
      );
}
