class Friend {
  const Friend({
    required this.id,
    required this.username,
    required this.since,
  });

  final String id;
  final String username;
  final DateTime since;

  factory Friend.fromMap(Map<String, dynamic> map) => Friend(
        id: map['friend_id']?.toString() ?? '',
        username: (map['username'] ?? '') as String,
        since: DateTime.tryParse(map['since']?.toString() ?? '') ??
            DateTime.now(),
      );
}
