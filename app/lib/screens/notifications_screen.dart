import 'package:flutter/material.dart';

import '../controllers/stamp_controller.dart';
import '../models/friend_request.dart';
import '../theme/palette.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({
    super.key,
    required this.controller,
    required this.isDark,
  });

  final StampController controller;
  final bool isDark;

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<FriendRequest> _requests = const [];
  bool _loading = true;

  StampController get controller => widget.controller;
  bool get isDark => widget.isDark;

  Color get bg => isDark ? Palette.bg : Palette.lightBg;
  Color get fg => isDark ? Palette.white : Palette.darkText;
  Color get muted => isDark ? Palette.muted : Palette.lightMuted;
  Color get surface => isDark ? Palette.surface : Palette.lightSurface;
  Color get border => isDark ? Palette.subtle : Palette.lightBorder;

  @override
  void initState() {
    super.initState();
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final requests = await controller.pendingFriendRequests();
    if (!mounted) return;
    setState(() {
      _requests = requests;
      _loading = false;
    });
  }

  Future<void> _accept(FriendRequest request) async {
    await controller.acceptFriendRequest(request);
    if (!mounted) return;
    setState(() => _requests.removeWhere((r) => r.id == request.id));
  }

  Future<void> _decline(FriendRequest request) async {
    await controller.declineFriendRequest(request);
    if (!mounted) return;
    setState(() => _requests.removeWhere((r) => r.id == request.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: fg,
        title: const Text(
          'NOTIFICATIONS',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 36),
          children: [
            Text(
              'FRIEND REQUESTS',
              style: TextStyle(
                color: muted,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Palette.orange,
                    ),
                  ),
                ),
              )
            else if (_requests.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Text(
                  'No pending friend requests.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 13,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ..._requests.map(
                (request) => _RequestCard(
                  request: request,
                  foreground: fg,
                  muted: muted,
                  surface: surface,
                  border: border,
                  onAccept: () => _accept(request),
                  onDecline: () => _decline(request),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    required this.request,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onAccept,
    required this.onDecline,
  });

  final FriendRequest request;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Palette.surfaceLight,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  request.username.isEmpty
                      ? '?'
                      : request.username[0].toUpperCase(),
                  style: const TextStyle(
                    color: Palette.orange,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${request.username} sent you a friend request.',
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Palette.orange,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onAccept,
                  child: const Text('ACCEPT'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: foreground,
                    side: BorderSide(color: border),
                  ),
                  onPressed: onDecline,
                  child: const Text('DECLINE'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
