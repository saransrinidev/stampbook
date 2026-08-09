import 'package:flutter/material.dart';

import '../controllers/stamp_controller.dart';
import '../models/friend.dart';
import '../theme/palette.dart';
import 'friend_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.username,
    required this.controller,
    required this.isDark,
    required this.onLogout,
  });

  final String? username;
  final StampController controller;
  final bool isDark;
  final Future<void> Function() onLogout;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<Friend> _friends = const [];
  bool _loadingFriends = true;
  bool _addingFriend = false;

  StampController get controller => widget.controller;
  bool get isDark => widget.isDark;

  Color get bg => isDark ? Palette.bg : Palette.lightBg;
  Color get fg => isDark ? Palette.white : Palette.darkText;
  Color get muted => isDark ? Palette.muted : Palette.lightMuted;
  Color get surface => isDark ? Palette.surface : Palette.lightSurface;
  Color get border => isDark ? Palette.subtle : Palette.lightBorder;

  String get _displayName {
    final name = widget.username?.trim() ?? '';
    return name.isEmpty ? 'TRAVELLER' : name;
  }

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  Future<void> _loadFriends() async {
    final friends = await controller.friendsFor();
    if (!mounted) return;
    setState(() {
      _friends = friends;
      _loadingFriends = false;
    });
  }

  Future<void> _addFriend() async {
    if (_addingFriend) return;
    final controller = TextEditingController();
    final username = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: surface,
        title: Text('ADD FRIEND', style: TextStyle(color: fg)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: TextStyle(color: fg),
          decoration: InputDecoration(
            hintText: 'Friend username',
            hintStyle: TextStyle(color: muted),
            border: OutlineInputBorder(
              borderSide: BorderSide(color: border),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, null),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('ADD'),
          ),
        ],
      ),
    );
    if (username == null || username.isEmpty) return;
    setState(() => _addingFriend = true);
    try {
      await widget.controller.sendFriendRequest(username);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: surface,
          content: Text(
            'Friend request sent to $username.',
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: surface,
          content: Text(
            error.toString(),
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _addingFriend = false);
    }
  }

  Future<void> _removeFriend(Friend friend) async {
    await widget.controller.removeFriend(friend);
    if (!mounted) return;
    await _loadFriends();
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
          'PROFILE',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
      ),
      body: SafeArea(
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            final stamps = controller.stamps;
            return ListView(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 36),
              children: [
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: border),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          color: Palette.orange,
                          size: 46,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        _displayName.toUpperCase(),
                        style: TextStyle(
                          color: fg,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(width: 48, height: 2, color: Palette.orange),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                Row(
                  children: [
                    _StatCell(
                      value: stamps.length.toString().padLeft(2, '0'),
                      label: 'PLACES',
                      foreground: fg,
                      muted: muted,
                      surface: surface,
                      border: border,
                    ),
                    const SizedBox(width: 10),
                    _StatCell(
                      value: stamps
                          .fold<int>(0, (sum, s) => sum + s.threadCount)
                          .toString()
                          .padLeft(2, '0'),
                      label: 'VISITS',
                      foreground: fg,
                      muted: muted,
                      surface: surface,
                      border: border,
                    ),
                    const SizedBox(width: 10),
                    _StatCell(
                      value: _friends.length.toString().padLeft(2, '0'),
                      label: 'FRIENDS',
                      foreground: fg,
                      muted: muted,
                      surface: surface,
                      border: border,
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Row(
                  children: [
                    Text(
                      'FRIENDS',
                      style: TextStyle(
                        color: muted,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _addingFriend ? null : _addFriend,
                      style: TextButton.styleFrom(
                        foregroundColor: Palette.orange,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: _addingFriend
                          ? const SizedBox.square(
                              dimension: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Palette.orange,
                              ),
                            )
                          : const Icon(Icons.person_add_alt, size: 16),
                      label: const Text('ADD FRIEND'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_loadingFriends)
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
                else if (_friends.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      'No friends yet. Add a friend by username to see them here.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 13,
                        height: 1.6,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  )
                else
                  ..._friends.map(
                    (friend) => _FriendTile(
                      friend: friend,
                      foreground: fg,
                      muted: muted,
                      surface: surface,
                      border: border,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => FriendProfileScreen(
                            friend: friend,
                            controller: controller,
                            isDark: isDark,
                          ),
                        ),
                      ),
                      onRemove: () => _removeFriend(friend),
                    ),
                  ),
                const SizedBox(height: 28),
                SizedBox(
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: widget.onLogout,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Palette.orange,
                      side: BorderSide(color: border),
                      shape: const StadiumBorder(),
                    ),
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text(
                      'SIGN OUT',
                      style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 2),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FriendTile extends StatelessWidget {
  const _FriendTile({
    required this.friend,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onTap,
    required this.onRemove,
  });

  final Friend friend;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Row(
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
                    friend.username.isEmpty
                        ? '?'
                        : friend.username[0].toUpperCase(),
                    style: const TextStyle(
                      color: Palette.orange,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  friend.username,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          IconButton(
            onPressed: onRemove,
            tooltip: 'Remove friend',
            icon: Icon(Icons.person_remove_outlined, color: muted, size: 18),
          ),
        ],
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({
    required this.value,
    required this.label,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
  });

  final String value;
  final String label;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: foreground,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: muted,
                fontSize: 7,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
