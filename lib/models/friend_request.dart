class FriendRequest {
  const FriendRequest({
    required this.id,
    required this.senderId,
    required this.username,
    required this.sentAt,
  });

  final String id;
  final String senderId;
  final String username;
  final DateTime sentAt;

  factory FriendRequest.fromMap(Map<String, dynamic> map) => FriendRequest(
        id: map['request_id']?.toString() ?? '',
        senderId: map['sender_id']?.toString() ?? '',
        username: (map['username'] ?? '') as String,
        sentAt: DateTime.tryParse(map['sent_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}
