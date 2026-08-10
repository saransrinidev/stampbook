import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../controllers/stamp_controller.dart';
import '../models/stamp.dart';
import '../theme/palette.dart';
import '../widgets/memory_dialog.dart';
import '../widgets/stamp_map_view.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'stamp_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.isDark,
    required this.onToggleTheme,
    required this.onLogout,
    this.userId,
    this.username,
  });

  final StampController controller;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final Future<void> Function() onLogout;
  final String? userId;
  final String? username;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  int _pendingRequests = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.loadForUser(widget.userId);
    _loadPendingRequests();
  }

  Future<void> _loadPendingRequests() async {
    final requests = await widget.controller.pendingFriendRequests();
    if (!mounted) return;
    setState(() => _pendingRequests = requests.length);
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationsScreen(
          controller: widget.controller,
          isDark: isDark,
        ),
      ),
    );
    _loadPendingRequests();
  }

  bool get isDark => widget.isDark;

  Color get bg => isDark ? Palette.bg : Palette.lightBg;
  Color get fg => isDark ? Palette.white : Palette.darkText;
  Color get muted => isDark ? Palette.muted : Palette.lightMuted;
  Color get cardBg => isDark ? Palette.surface : Palette.lightSurface;
  Color get border => isDark ? Palette.subtle : Palette.lightBorder;

  Future<void> _capture() async {
    try {
      final result = await widget.controller.captureStamp();
      if (!mounted) return;
      final stamp = result.stamp;
      final memory = await _askForMemory(stamp);
      if (!mounted) return;
      if (memory != null && memory.trim().isNotEmpty) {
        await widget.controller.saveMemory(stamp, memory);
      }
      if (!mounted) return;
      setState(() => _tab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: Text(
            result.isRevisit
                ? 'You revisited ${stamp.country}.'
                : '${stamp.country} added to your passport.',
            style: TextStyle(color: fg),
          ),
        ),
      );
    } on AlreadyStampedTodayException catch (error) {
      if (!mounted) return;
      await _showAlreadyStampedDialog(error.stamp);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: Text(
            error.toString(),
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    }
  }

  Future<void> _showAlreadyStampedDialog(Stamp stamp) async {
    final edit = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: cardBg,
        title: const Text(
          'ALREADY STAMPED',
          style: TextStyle(color: Palette.orange, fontWeight: FontWeight.w800, letterSpacing: 1),
        ),
        content: Text(
          'You already stamped ${stamp.country} today.\nTap to edit your memories.',
          style: TextStyle(color: fg, height: 1.6),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('NOT NOW'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('EDIT MEMORIES'),
          ),
        ],
      ),
    );
    if (edit == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => StampDetailScreen(
            stamp: stamp,
            isDark: isDark,
            controller: widget.controller,
          ),
        ),
      );
    }
  }

  Future<void> _openProfile() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          username: widget.username,
          controller: widget.controller,
          isDark: isDark,
          onLogout: widget.onLogout,
        ),
      ),
    );
    _loadPendingRequests();
  }

  Future<void> _logout() async {
    try {
      await widget.onLogout();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: cardBg,
          content: Text(
            error.toString(),
            style: const TextStyle(color: Palette.orange),
          ),
        ),
      );
    }
  }

  Future<String?> _askForMemory(Stamp stamp) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => MemoryDialog(
        locationName: stamp.locationName,
        background: cardBg,
        foreground: fg,
        muted: muted,
        border: border,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: _openProfile,
          tooltip: 'Profile',
          icon: Icon(Icons.person_outline, color: muted, size: 22),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(Palette.orange),
            const SizedBox(width: 5),
            _dot(Palette.peach),
            const SizedBox(width: 5),
            _dot(Palette.silver),
            const SizedBox(width: 12),
            Text(
              'STAMPBOOK',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: fg,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: _openNotifications,
                tooltip: 'Notifications',
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: muted,
                  size: 22,
                ),
              ),
              if (_pendingRequests > 0)
                Positioned(
                  top: 4,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Palette.orange,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_pendingRequests',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            onPressed: widget.onToggleTheme,
            tooltip: 'Toggle theme',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              color: muted,
              size: 20,
            ),
          ),
          IconButton(
            onPressed: _logout,
            tooltip: 'Sign out',
            icon: Icon(Icons.logout_rounded, color: muted, size: 20),
          ),
        ],
      ),
      body: SafeArea(
        child: switch (_tab) {
          0 => _CapturePage(
              controller: widget.controller,
              onCapture: _capture,
              isDark: isDark,
              username: widget.username,
            ),
          1 => _StampsPage(controller: widget.controller, isDark: isDark),
          _ => _MapPage(controller: widget.controller, isDark: isDark),
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bg,
          border: Border(top: BorderSide(color: border, width: 0.5)),
        ),
        child: NavigationBar(
          backgroundColor: bg,
          surfaceTintColor: Colors.transparent,
          indicatorColor: isDark ? Palette.surfaceLight : Palette.lightSurfaceAlt,
          selectedIndex: _tab,
          onDestinationSelected: (value) => setState(() => _tab = value),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: [
            NavigationDestination(
              icon: Icon(Icons.location_on_outlined, color: muted),
              selectedIcon:
                  const Icon(Icons.location_on, color: Palette.orange),
              label: 'Capture',
            ),
            NavigationDestination(
              icon: Icon(Icons.auto_stories_outlined, color: muted),
              selectedIcon:
                  const Icon(Icons.auto_stories, color: Palette.orange),
              label: 'My Stamps',
            ),
            NavigationDestination(
              icon: Icon(Icons.map_outlined, color: muted),
              selectedIcon: const Icon(Icons.map, color: Palette.orange),
              label: 'Map',
            ),
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color) => Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

// ─── Capture Page ───────────────────────────────────────────────────────────

class _CapturePage extends StatelessWidget {
  const _CapturePage({
    required this.controller,
    required this.onCapture,
    required this.isDark,
    this.username,
  });

  final StampController controller;
  final Future<void> Function() onCapture;
  final bool isDark;
  final String? username;

  @override
  Widget build(BuildContext context) {
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final border = isDark ? Palette.subtle : Palette.lightBorder;
    final surface = isDark ? Palette.surface : Palette.lightSurface;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _EditorialRail(
                  foreground: foreground,
                  muted: muted,
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Align(
                        alignment: Alignment.center,
                        child: _LocatorSeal(
                          foreground: foreground,
                          border: border,
                          surface: surface,
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        username == null || username!.trim().isEmpty
                            ? 'WELCOME'
                            : 'WELCOME, ${username!.trim().toUpperCase()}',
                        style: TextStyle(
                          color: Palette.orange,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'CAPTURE\nYOUR NEXT\nSTAMP',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: foreground,
                          letterSpacing: -1.5,
                          height: 0.96,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        width: 52,
                        height: 2,
                        color: Palette.orange,
                      ),
                      const SizedBox(height: 15),
                      Text(
                        'WE WILL USE YOUR CURRENT\nLOCATION TO FIND THE COUNTRY\nAND STAMP YOUR PASSPORT.',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: muted,
                          letterSpacing: 2.1,
                          height: 1.8,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Transform.rotate(
                          angle: -0.09,
                          child: _BoardingPass(
                            foreground: foreground,
                            muted: muted,
                            border: border,
                            surface: surface,
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 58,
                        child: OutlinedButton(
                          onPressed: controller.isCapturing ? null : onCapture,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: foreground,
                            disabledForegroundColor: muted,
                            side: BorderSide(
                              color: controller.isCapturing
                                  ? border
                                  : foreground,
                              width: 1,
                            ),
                            shape: const StadiumBorder(),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (controller.isCapturing)
                                SizedBox.square(
                                  dimension: 19,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: foreground,
                                  ),
                                )
                              else
                                const Icon(
                                  Icons.camera_alt_outlined,
                                  color: Palette.orange,
                                  size: 22,
                                ),
                              const SizedBox(width: 14),
                              Text(
                                controller.isCapturing
                                    ? 'LOCATING...'
                                    : 'CAPTURE STAMP',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EditorialRail extends StatelessWidget {
  const _EditorialRail({required this.foreground, required this.muted});

  final Color foreground;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 34,
      child: Column(
        children: [
          RotatedBox(
            quarterTurns: 3,
            child: Text(
              'STAMPBOOK  /  DIGITAL PASSPORT',
              style: TextStyle(
                color: muted,
                fontSize: 7,
                fontWeight: FontWeight.w600,
                letterSpacing: 2,
              ),
            ),
          ),
          Expanded(
            child: Container(
              width: 1,
              margin: const EdgeInsets.symmetric(vertical: 14),
              color: muted.withValues(alpha: 0.35),
            ),
          ),
          const RotatedBox(
            quarterTurns: 3,
            child: Text(
              '01',
              style: TextStyle(
                color: Palette.orange,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Icon(Icons.public, color: foreground, size: 18),
          const SizedBox(height: 22),
          RotatedBox(
            quarterTurns: 3,
            child: Text(
              'COLLECT EXPERIENCES\nNOT JUST PLACES',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 7,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.8,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocatorSeal extends StatelessWidget {
  const _LocatorSeal({
    required this.foreground,
    required this.border,
    required this.surface,
  });

  final Color foreground;
  final Color border;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: surface,
        border: Border.all(color: border),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: border, width: 0.7),
            ),
          ),
          Icon(Icons.public, color: foreground, size: 40),
          Positioned(top: 8, child: _tick(foreground, 10, 1)),
          Positioned(bottom: 8, child: _tick(foreground, 10, 1)),
          Positioned(left: 8, child: _tick(foreground, 1, 10)),
          Positioned(right: 8, child: _tick(foreground, 1, 10)),
        ],
      ),
    );
  }

  Widget _tick(Color color, double width, double height) => Container(
        width: width,
        height: height,
        color: color.withValues(alpha: 0.6),
      );
}

class _BoardingPass extends StatelessWidget {
  const _BoardingPass({
    required this.foreground,
    required this.muted,
    required this.border,
    required this.surface,
  });

  final Color foreground;
  final Color muted;
  final Color border;
  final Color surface;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 228,
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: foreground, width: 1.2),
        borderRadius: BorderRadius.circular(4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.09),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: Palette.orange,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  'READY TO CAPTURE',
                  style: TextStyle(
                    color: foreground,
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.3,
                  ),
                ),
                const Spacer(),
                Text('•', style: TextStyle(color: muted)),
              ],
            ),
          ),
          Divider(height: 1, color: border),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Icon(Icons.flight, color: foreground, size: 28),
          ),
          Divider(height: 1, color: border),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'NEW MEMORY',
              style: TextStyle(
                color: Palette.orange,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Stamps Collection Page ─────────────────────────────────────────────────

class _StampsPage extends StatefulWidget {
  const _StampsPage({required this.controller, required this.isDark});

  final StampController controller;
  final bool isDark;

  @override
  State<_StampsPage> createState() => _StampsPageState();
}

enum _StampSort {
  newest,
  oldest,
  nameAsc,
  nameDesc,
  mostVisits,
}

enum _StampFilter {
  all,
  revisited,
}

class _StampsPageState extends State<_StampsPage> {
  final _searchController = TextEditingController();
  _StampSort _sort = _StampSort.newest;
  _StampFilter _filter = _StampFilter.all;
  String _probeResult = '';
  String? _probeUrl;
  Uint8List? _probeBytes;

  StampController get controller => widget.controller;
  bool get isDark => widget.isDark;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _runProbe(String url) async {
    if (_probeResult.isNotEmpty && _probeUrl == url) return;
    _probeUrl = url;
    setState(() => _probeResult = 'probing...');
    try {
      final client = HttpClient();
      try {
        final req = await client.getUrl(Uri.parse(url));
        final res = await req.close();
        final data = <int>[];
        await for (final chunk in res) {
          data.addAll(chunk);
        }
        final status = res.statusCode;
        final ct = res.headers.contentType?.mimeType ?? '?';
        setState(() {
          _probeResult = 'HTTP $status $ct ${data.length} bytes';
          _probeBytes = Uint8List.fromList(data);
        });
      } finally {
        client.close();
      }
    } catch (e) {
      setState(() => _probeResult = 'NETWORK ERROR: $e');
    }
  }

  List<Stamp> _visibleStamps(List<Stamp> stamps) {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = stamps.where((s) {
      final matchesFilter = _filter == _StampFilter.all || s.threadCount > 1;
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return (s.country.toLowerCase().contains(query) ||
          (s.city ?? '').toLowerCase().contains(query) ||
          (s.region ?? '').toLowerCase().contains(query) ||
          s.memory.toLowerCase().contains(query));
    }).toList();

    filtered.sort((a, b) {
      switch (_sort) {
        case _StampSort.newest:
          return b.capturedAt.compareTo(a.capturedAt);
        case _StampSort.oldest:
          return a.capturedAt.compareTo(b.capturedAt);
        case _StampSort.nameAsc:
          return a.country.toLowerCase().compareTo(b.country.toLowerCase());
        case _StampSort.nameDesc:
          return b.country.toLowerCase().compareTo(a.country.toLowerCase());
        case _StampSort.mostVisits:
          return b.threadCount.compareTo(a.threadCount);
      }
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final border = isDark ? Palette.subtle : Palette.lightBorder;
    final cardBg = isDark ? Palette.surface : Palette.lightSurface;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final stamps = controller.stamps;
        final visible = _visibleStamps(stamps);
        final imageError = controller.stampImageError;
        final imageCount = controller.stampImageUrls.length;

        return RefreshIndicator(
          color: Palette.orange,
          backgroundColor: cardBg,
          onRefresh: controller.refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              if (imageError != null || imageCount == 0)
                SliverToBoxAdapter(
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: border),
                    ),
                    child: Text(
                      imageError != null
                          ? 'DEBUG stamp images: ERROR $imageError'
                          : 'DEBUG stamp images: none loaded',
                      style: TextStyle(
                        color: Palette.orange,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Palette.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Palette.orange, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DBG imgCount=$imageCount'
                        '${stamps.isEmpty ? " (no stamps)" : " firstRegion=${stamps.first.region}"}'
                        '${controller.imageUrlForRegion(stamps.isEmpty ? null : stamps.first.region) == null ? " URL=NULL" : " URL=OK"}',
                        style: const TextStyle(
                          color: Palette.orange,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (stamps.isNotEmpty)
                        Builder(
                          builder: (context) {
                            final url = controller.imageUrlForRegion(
                              stamps.first.region,
                            );
                            if (url != null) {
                              WidgetsBinding.instance
                                  .addPostFrameCallback((_) {
                                _runProbe(url);
                              });
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'DOWNLOAD: $_probeResult',
                                    style: const TextStyle(
                                      color: Palette.orange,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (_probeBytes != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      width: 90,
                                      height: 90,
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: Palette.orange,
                                          width: 1,
                                        ),
                                        color: Colors.white,
                                      ),
                                      child: _probeBytes!.length > 100
                                          ? Image.memory(
                                              _probeBytes!,
                                              fit: BoxFit.cover,
                                              errorBuilder: (context, error,
                                                  stack) {
                                                return Center(
                                                  child: Text(
                                                    'DECODE ERR $error',
                                                    style: const TextStyle(
                                                      color: Palette.orange,
                                                      fontSize: 7,
                                                    ),
                                                  ),
                                                );
                                              },
                                            )
                                          : const SizedBox.shrink(),
                                    ),
                                  ],
                                ],
                              );
                            }
                            return const SizedBox.shrink();
                          },
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MY STAMPS',
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 2,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                stamps.isEmpty
                                    ? 'YOUR PASSPORT IS READY TO BE FILLED'
                                    : '${visible.length.toString().padLeft(2, '0')} OF ${stamps.length.toString().padLeft(2, '0')} SHOWING',
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          stamps.length.toString().padLeft(2, '0'),
                          style: const TextStyle(
                            color: Palette.orange,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    if (stamps.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _StatsBar(
                        stamps: stamps,
                        foreground: foreground,
                        muted: muted,
                        surface: cardBg,
                        border: border,
                      ),
                      const SizedBox(height: 14),
                      _SearchField(
                        controller: _searchController,
                        foreground: foreground,
                        muted: muted,
                        border: border,
                        surface: cardBg,
                        onChanged: (_) => setState(() {}),
                        onClear: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 12),
                      _ControlsRow(
                        sort: _sort,
                        filter: _filter,
                        foreground: foreground,
                        muted: muted,
                        surface: cardBg,
                        border: border,
                        onSortChanged: (value) => setState(() => _sort = value),
                        onFilterChanged: (value) =>
                            setState(() => _filter = value),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (stamps.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyStampsState(
                  foreground: foreground,
                  muted: muted,
                  border: border,
                  cardBg: cardBg,
                ),
              )
            else if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _NoResultsState(
                  foreground: foreground,
                  muted: muted,
                  border: border,
                  cardBg: cardBg,
                  onReset: () {
                    _searchController.clear();
                    _filter = _StampFilter.all;
                    setState(() {});
                  },
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: 1,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final stamp = visible[index];
                      return _StampCard(
                        controller: controller,
                        stamp: stamp,
                        index: index,
                        isDark: isDark,
                        imageUrl: controller.imageUrlForRegion(stamp.region),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => StampDetailScreen(
                              stamp: stamp,
                              isDark: isDark,
                              controller: controller,
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: visible.length,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MapPage extends StatelessWidget {
  const _MapPage({required this.controller, required this.isDark});

  final StampController controller;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final border = isDark ? Palette.subtle : Palette.lightBorder;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final stamps = controller.stamps;
        final plotted =
            stamps.where((s) => s.latitude != null && s.longitude != null).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TRAVEL MAP',
                          style: TextStyle(
                            color: foreground,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          plotted.isEmpty
                              ? 'CAPTURE A STAMP TO SEE IT ON THE MAP'
                              : '${plotted.length.toString().padLeft(2, '0')} DESTINATIONS PLOTTED',
                          style: TextStyle(
                            color: muted,
                            fontSize: 8,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    plotted.length.toString().padLeft(2, '0'),
                    style: const TextStyle(
                      color: Palette.orange,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: controller.refresh,
                    tooltip: 'Refresh',
                    icon: Icon(Icons.refresh, color: muted, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: StampMapView(
                          stamps: stamps,
                          isDark: isDark,
                          onStampTap: (stamp) =>
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => StampDetailScreen(
                                    stamp: stamp,
                                    isDark: isDark,
                                    controller: controller,
                                  ),
                                ),
                              ),
                        ),
                      ),
                      if (plotted.isNotEmpty)
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Palette.surfaceLight
                                  : Palette.lightSurface,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: border),
                            ),
                            child: Text(
                              '${plotted.length} '
                              '${plotted.length == 1 ? 'STAMP' : 'STAMPS'}',
                              style: TextStyle(
                                color: foreground,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                        ),
                      if (stamps.isNotEmpty)
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 12,
                          child: _LatestStampCard(
                            stamp: stamps.first,
                            isDark: isDark,
                            foreground: foreground,
                            muted: muted,
                            border: border,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => StampDetailScreen(
                                  stamp: stamps.first,
                                  isDark: isDark,
                                  controller: controller,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LatestStampCard extends StatelessWidget {
  const _LatestStampCard({
    required this.stamp,
    required this.isDark,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.onTap,
  });

  final Stamp stamp;
  final bool isDark;
  final Color foreground;
  final Color muted;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? Palette.surfaceLight : Palette.lightSurface;
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark ? Palette.surface : Palette.lightSurfaceAlt,
                  shape: BoxShape.circle,
                  border: Border.all(color: Palette.orange, width: 1.2),
                ),
                child: Text(
                  (stamp.countryCode ?? 'SB').toUpperCase(),
                  style: const TextStyle(
                    color: Palette.orange,
                    fontSize: 8,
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
                    Row(
                      children: [
                        Text(
                          'LATEST STAMP',
                          style: TextStyle(
                            color: Palette.orange,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.6,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (stamp.city ?? stamp.country).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: foreground,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stamp.country}  ·  ${_formatMapDate(stamp.capturedAt)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  static String _formatMapDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _StatsBar extends StatelessWidget {
  const _StatsBar({
    required this.stamps,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
  });

  final List<Stamp> stamps;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final totalVisits = stamps.fold<int>(0, (sum, s) => sum + s.threadCount);
    final regions = stamps
        .where((s) => s.region != null && s.region!.isNotEmpty)
        .map((s) => s.region!)
        .toSet()
        .length;

    return Row(
      children: [
        _StatCell(
          value: stamps.length.toString().padLeft(2, '0'),
          label: 'COUNTRIES',
          foreground: foreground,
          muted: muted,
          surface: surface,
          border: border,
          expand: true,
        ),
        const SizedBox(width: 10),
        _StatCell(
          value: totalVisits.toString().padLeft(2, '0'),
          label: 'VISITS',
          foreground: foreground,
          muted: muted,
          surface: surface,
          border: border,
          expand: true,
        ),
        const SizedBox(width: 10),
        _StatCell(
          value: regions.toString().padLeft(2, '0'),
          label: 'AREAS',
          foreground: foreground,
          muted: muted,
          surface: surface,
          border: border,
          expand: true,
        ),
      ],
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
    required this.expand,
  });

  final String value;
  final String label;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final bool expand;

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

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.foreground,
    required this.muted,
    required this.border,
    required this.surface,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final Color foreground;
  final Color muted;
  final Color border;
  final Color surface;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          Icon(Icons.search, color: muted, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: TextStyle(color: foreground, fontSize: 14),
              cursorColor: Palette.orange,
              decoration: InputDecoration(
                hintText: 'Search stamps...',
                hintStyle: TextStyle(color: muted, fontSize: 13),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    onPressed: onClear,
                    tooltip: 'Clear search',
                    icon: Icon(Icons.close, color: muted, size: 18),
                  ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _ControlsRow extends StatelessWidget {
  const _ControlsRow({
    required this.sort,
    required this.filter,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onSortChanged,
    required this.onFilterChanged,
  });

  final _StampSort sort;
  final _StampFilter filter;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final ValueChanged<_StampSort> onSortChanged;
  final ValueChanged<_StampFilter> onFilterChanged;

  static const _sortLabels = <_StampSort, String>{
    _StampSort.newest: 'Newest',
    _StampSort.oldest: 'Oldest',
    _StampSort.nameAsc: 'Name A-Z',
    _StampSort.nameDesc: 'Name Z-A',
    _StampSort.mostVisits: 'Most visited',
  };

  static const _filterLabels = <_StampFilter, String>{
    _StampFilter.all: 'All',
    _StampFilter.revisited: 'Revisited',
  };

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _ControlButton(
            icon: Icons.swap_vert,
            label: _sortLabels[sort]!,
            foreground: foreground,
            muted: muted,
            surface: surface,
            border: border,
            onTap: () async {
              final result = await showModalBottomSheet<_StampSort>(
                context: context,
                backgroundColor: surface,
                builder: (sheetContext) => _OptionSheet<_StampSort>(
                  title: 'SORT BY',
                  options: _sortLabels,
                  selected: sort,
                  foreground: foreground,
                  muted: muted,
                  border: border,
                ),
              );
              if (result != null) onSortChanged(result);
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _ControlButton(
            icon: Icons.filter_list,
            label: _filterLabels[filter]!,
            foreground: foreground,
            muted: muted,
            surface: surface,
            border: border,
            onTap: () async {
              final result = await showModalBottomSheet<_StampFilter>(
                context: context,
                backgroundColor: surface,
                builder: (sheetContext) => _OptionSheet<_StampFilter>(
                  title: 'FILTER',
                  options: _filterLabels,
                  selected: filter,
                  foreground: foreground,
                  muted: muted,
                  border: border,
                ),
              );
              if (result != null) onFilterChanged(result);
            },
          ),
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.label,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Palette.orange, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionSheet<T> extends StatelessWidget {
  const _OptionSheet({
    required this.title,
    required this.options,
    required this.selected,
    required this.foreground,
    required this.muted,
    required this.border,
  });

  final String title;
  final Map<T, String> options;
  final T selected;
  final Color foreground;
  final Color muted;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                title,
                style: TextStyle(
                  color: muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ),
          ),
          ...options.entries.map(
            (entry) => ListTile(
              onTap: () => Navigator.pop(context, entry.key),
              title: Text(
                entry.value,
                style: TextStyle(
                  color: foreground,
                  fontSize: 14,
                  fontWeight: entry.key == selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
              trailing: entry.key == selected
                  ? const Icon(Icons.check, color: Palette.orange, size: 20)
                  : null,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _NoResultsState extends StatelessWidget {
  const _NoResultsState({
    required this.foreground,
    required this.muted,
    required this.border,
    required this.cardBg,
    required this.onReset,
  });

  final Color foreground;
  final Color muted;
  final Color border;
  final Color cardBg;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: border),
              ),
              child: const Icon(Icons.search_off, color: Palette.orange, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              'NO MATCHES',
              style: TextStyle(
                color: foreground,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'No stamps match your search or filter.\nTry a different term.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: onReset,
              style: OutlinedButton.styleFrom(
                foregroundColor: Palette.orange,
                side: BorderSide(color: border),
                shape: const StadiumBorder(),
              ),
              child: const Text('CLEAR FILTERS'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyStampsState extends StatelessWidget {
  const _EmptyStampsState({
    required this.foreground,
    required this.muted,
    required this.border,
    required this.cardBg,
  });

  final Color foreground;
  final Color muted;
  final Color border;
  final Color cardBg;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: border),
              ),
              child: const Icon(Icons.public, color: Palette.orange, size: 40),
            ),
            const SizedBox(height: 24),
            Text(
              'NO STAMPS YET',
              style: TextStyle(
                color: foreground,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Head to the Capture tab to stamp your first country.\nYour collected places will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
                fontWeight: FontWeight.w500,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StampCard extends StatefulWidget {
  const _StampCard({
    required this.controller,
    required this.stamp,
    required this.index,
    required this.isDark,
    required this.onTap,
    this.imageUrl,
  });

  final StampController controller;
  final Stamp? stamp;
  final int index;
  final bool isDark;
  final VoidCallback? onTap;
  final String? imageUrl;

  @override
  State<_StampCard> createState() => _StampCardState();
}

class _StampCardState extends State<_StampCard> {
  StampController get controller => widget.controller;
  Stamp? get stamp => widget.stamp;
  int get index => widget.index;
  bool get isDark => widget.isDark;
  VoidCallback? get onTap => widget.onTap;
  String? get imageUrl => widget.imageUrl;

  bool get isEmpty => stamp == null;

  /// Artwork URL for this stamp's region, only when the card holds a real
  /// stamp (empty placeholder cards always keep the placeholder art).
  String? get _image => isEmpty ? null : imageUrl;

  Widget _placeholderImage() {
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: _PlaceholderImagePainter(
            color: Palette.darkText.withValues(alpha: 0.10),
          ),
        ),
        Center(
          child: Icon(
            isEmpty ? Icons.image_outlined : Icons.public,
            color: Palette.darkText.withValues(alpha: 0.28),
            size: 32,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final paper = isDark ? const Color(0xFFEAE8E3) : Palette.lightSurface;
    final frame = isDark ? Palette.surfaceLight : Palette.lightSurfaceAlt;
    final imagePlaceholder = isDark
        ? const Color(0xFFD8D6D1)
        : const Color(0xFFE7E9EA);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: frame,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isDark ? Palette.subtle : Palette.lightBorder,
                width: 0.8,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipPath(
              clipper: _PerforatedStampClipper(),
              child: ColoredBox(
                color: paper,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: imagePlaceholder,
                            border: Border.all(
                              color: Palette.darkText.withValues(alpha: 0.15),
                              width: 0.7,
                            ),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (_image != null)
                                _StampArtwork(
                                  bytes: controller.stampImageBytesOf(
                                    stamp!.region,
                                  ),
                                  placeholder: _placeholderImage,
                                )
                              else
                                _placeholderImage(),
                              if (!isEmpty)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: index.isEven
                                            ? Palette.orange
                                            : Palette.darkText.withValues(
                                                alpha: 0.35,
                                              ),
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.flight,
                                      size: 15,
                                      color: index.isEven
                                          ? Palette.orange
                                          : Palette.darkText.withValues(
                                              alpha: 0.35,
                                            ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        isEmpty
                            ? 'EMPTY STAMP'
                            : (stamp!.city ?? stamp!.country).toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Palette.darkText,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                      if (!isEmpty)
                        Text(
                          'R:${(stamp!.region ?? "null")} '
                          '${_image == null ? "NOURL" : (controller.stampImageBytesOf(stamp!.region) == null ? "NOBYTES" : "OK ${controller.stampImageBytesOf(stamp!.region)!.length}")}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Palette.orange,
                            fontSize: 7,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isEmpty
                                  ? '--'
                                  : (stamp!.region != null
                                          ? '${stamp!.region}, ${stamp!.country}'
                                          : stamp!.country)
                                      .toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Palette.darkText.withValues(alpha: 0.55),
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              isEmpty
                                  ? '--.--.----'
                                  : _formatDate(stamp!.capturedAt),
                              style: TextStyle(
                                color: Palette.darkText.withValues(alpha: 0.55),
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Text(
                            (index + 1).toString().padLeft(2, '0'),
                            style: TextStyle(
                              color: index == 0
                                  ? Palette.orange
                                  : Palette.darkText.withValues(alpha: 0.4),
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!isEmpty && stamp!.threadCount > 0)
            Positioned(
              bottom: -8,
              left: -8,
              child: Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Palette.orange,
                  shape: BoxShape.circle,
                  border: Border.all(color: frame, width: 2),
                ),
                child: Text(
                  '${stamp!.threadCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.'
      '${date.year}';
}

class _PerforatedStampClipper extends CustomClipper<Path> {
  static const double notchRadius = 2.6;
  static const double spacing = 10;

  @override
  Path getClip(Size size) {
    final path = Path()..addRect(Offset.zero & size);
    for (double x = spacing / 2; x < size.width; x += spacing) {
      path.addOval(Rect.fromCircle(center: Offset(x, 0), radius: notchRadius));
      path.addOval(
        Rect.fromCircle(center: Offset(x, size.height), radius: notchRadius),
      );
    }
    for (double y = spacing / 2; y < size.height; y += spacing) {
      path.addOval(Rect.fromCircle(center: Offset(0, y), radius: notchRadius));
      path.addOval(
        Rect.fromCircle(center: Offset(size.width, y), radius: notchRadius),
      );
    }
    return Path.combine(
      PathOperation.difference,
      Path()..addRect(Offset.zero & size),
      path..fillType = PathFillType.evenOdd,
    );
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _PlaceholderImagePainter extends CustomPainter {
  const _PlaceholderImagePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 0.7
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, Offset(size.width, size.height), paint);
    canvas.drawLine(Offset(size.width, 0), Offset(0, size.height), paint);
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _PlaceholderImagePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _StampArtwork extends StatelessWidget {
  const _StampArtwork({required this.bytes, required this.placeholder});

  final Uint8List? bytes;
  final Widget Function() placeholder;

  @override
  Widget build(BuildContext context) {
    if (bytes == null || bytes!.isEmpty) return placeholder();
    return Image.memory(
      bytes!,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (context, error, stack) => placeholder(),
    );
  }
}
