import 'package:flutter/material.dart';

import '../controllers/stamp_controller.dart';
import '../models/friend.dart';
import '../models/stamp.dart';
import '../theme/palette.dart';
import 'stamp_detail_screen.dart';

class FriendProfileScreen extends StatefulWidget {
  const FriendProfileScreen({
    super.key,
    required this.friend,
    required this.controller,
    required this.isDark,
  });

  final Friend friend;
  final StampController controller;
  final bool isDark;

  @override
  State<FriendProfileScreen> createState() => _FriendProfileScreenState();
}

class _FriendProfileScreenState extends State<FriendProfileScreen> {
  List<Stamp> _stamps = const [];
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
    _loadStamps();
  }

  Future<void> _loadStamps() async {
    final stamps = await controller.stampsForUser(widget.friend.id);
    if (!mounted) return;
    setState(() {
      _stamps = stamps;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final friend = widget.friend;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: fg,
        title: const Text(
          'FRIEND PROFILE',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 36),
          children: [
            Center(
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      friend.username.isEmpty
                          ? '?'
                          : friend.username[0].toUpperCase(),
                      style: const TextStyle(
                        color: Palette.orange,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    friend.username.toUpperCase(),
                    style: TextStyle(
                      color: fg,
                      fontSize: 22,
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
                  value: _stamps.length.toString().padLeft(2, '0'),
                  label: 'PLACES',
                  foreground: fg,
                  muted: muted,
                  surface: surface,
                  border: border,
                ),
                const SizedBox(width: 10),
                _StatCell(
                  value: _stamps
                      .fold<int>(0, (sum, s) => sum + s.threadCount)
                      .toString()
                      .padLeft(2, '0'),
                  label: 'VISITS',
                  foreground: fg,
                  muted: muted,
                  surface: surface,
                  border: border,
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'STAMPED PLACES',
              style: TextStyle(
                color: muted,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(height: 12),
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
            else if (_stamps.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Text(
                  '${friend.username} has not stamped any places yet.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 13,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ..._stamps.map(
                (stamp) => _FriendStampTile(
                  stamp: stamp,
                  foreground: fg,
                  muted: muted,
                  surface: surface,
                  border: border,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => StampDetailScreen(
                        stamp: stamp,
                        isDark: isDark,
                        controller: controller,
                        readOnly: true,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FriendStampTile extends StatelessWidget {
  const _FriendStampTile({
    required this.stamp,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onTap,
  });

  final Stamp stamp;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Palette.surfaceLight,
                shape: BoxShape.circle,
                border: Border.all(color: Palette.orange, width: 1.2),
              ),
              child: Text(
                (stamp.countryCode ?? 'SB').toUpperCase(),
                style: const TextStyle(
                  color: Palette.orange,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (stamp.city ?? stamp.country).toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    stamp.country,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            if (stamp.threadCount > 0)
              Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Palette.orange,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${stamp.threadCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: muted, size: 20),
          ],
        ),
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
