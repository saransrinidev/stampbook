import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../controllers/stamp_controller.dart';
import '../models/stamp.dart';
import '../theme/palette.dart';
import '../widgets/memory_dialog.dart';

class StampDetailScreen extends StatefulWidget {
  const StampDetailScreen({
    super.key,
    required this.stamp,
    required this.isDark,
    required this.controller,
    this.readOnly = false,
  });

  final Stamp stamp;
  final bool isDark;
  final StampController controller;
  final bool readOnly;

  @override
  State<StampDetailScreen> createState() => _StampDetailScreenState();
}

class _StampDetailScreenState extends State<StampDetailScreen> {
  List<StampThread> _threads = const [];
  List<ThreadPhoto> _stampPhotos = const [];
  final Map<String, String> _stampPhotoUrls = {};
  bool _loading = true;
  bool _loadingStampPhotos = true;
  late int _threadCount;

  Stamp get stamp => widget.stamp;
  bool get isDark => widget.isDark;

  @override
  void initState() {
    super.initState();
    _threadCount = stamp.threadCount;
    _loadThreads();
    _loadStampPhotos();
  }

  Future<void> _loadStampPhotos() async {
    final photos = widget.readOnly
        ? await widget.controller.friendStampPhotos(stamp)
        : await widget.controller.stampPhotos(stamp);
    final urls = <String, String>{};
    for (final photo in photos) {
      try {
        final url = await widget.controller.photoUrl(photo.storagePath);
        if (url != null && url.isNotEmpty) urls[photo.storagePath] = url;
      } catch (error) {
        debugPrint('Could not load stamp photo URL: $error');
      }
    }
    if (!mounted) return;
    setState(() {
      _stampPhotos = photos;
      _stampPhotoUrls
        ..clear()
        ..addAll(urls);
      _loadingStampPhotos = false;
    });
  }

  Future<void> _loadThreads() async {
    final threads = widget.readOnly
        ? await widget.controller.friendThreadsFor(stamp)
        : await widget.controller.threadsFor(stamp);
    if (!mounted) return;
    setState(() {
      _threads = threads;
      _threadCount = threads.length;
      _loading = false;
    });
  }

  Future<void> _addMemory() async {
    final background = isDark ? Palette.bg : Palette.lightBg;
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final border = isDark ? Palette.subtle : Palette.lightBorder;
    final memory = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MemoryDialog(
        locationName: stamp.locationName,
        background: background,
        foreground: foreground,
        muted: muted,
        border: border,
        title: 'ADD ANOTHER MEMORY',
        hintText: 'What happened on this visit?',
      ),
    );
    if (memory == null || memory.isEmpty) return;
    await widget.controller.saveMemory(stamp, memory);
    if (!mounted) return;
    await _loadThreads();
  }

  Future<void> _editThread(StampThread thread) async {
    final background = isDark ? Palette.bg : Palette.lightBg;
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final border = isDark ? Palette.subtle : Palette.lightBorder;
    final memory = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MemoryDialog(
        locationName: stamp.locationName,
        background: background,
        foreground: foreground,
        muted: muted,
        border: border,
        initialText: thread.memory,
        title: 'EDIT MEMORY',
        confirmLabel: 'SAVE CHANGES',
      ),
    );
    if (memory == null || memory.isEmpty || memory == thread.memory) return;
    await widget.controller.updateThread(thread, memory);
    if (!mounted) return;
    await _loadThreads();
  }

  Future<void> _deleteThread(StampThread thread) async {
    final confirmed = await _confirmDelete(
      'DELETE THIS MEMORY?',
      'This memory entry will be removed permanently.',
    );
    if (!confirmed) return;
    await widget.controller.deleteThread(thread, stamp);
    if (!mounted) return;
    await _loadThreads();
  }

  Future<void> _deleteStamp() async {
    final confirmed = await _confirmDelete(
      'DELETE THIS STAMP?',
      'The ${stamp.country} stamp and all of its memories will be removed permanently.',
    );
    if (!confirmed) return;
    await widget.controller.deleteStamp(stamp);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<bool> _confirmDelete(String title, String message) async {
    final foreground = isDark ? Palette.white : Palette.darkText;
    final background = isDark ? Palette.bg : Palette.lightBg;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: background,
        title: Text(title, style: TextStyle(color: foreground)),
        content: Text(message, style: TextStyle(color: foreground)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final background = isDark ? Palette.bg : Palette.lightBg;
    final foreground = isDark ? Palette.white : Palette.darkText;
    final muted = isDark ? Palette.muted : Palette.lightMuted;
    final surface = isDark ? Palette.surface : Palette.lightSurface;
    final border = isDark ? Palette.subtle : Palette.lightBorder;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: foreground,
        title: const Text(
          'STAMP JOURNAL',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 2),
        ),
        actions: [
          if (!widget.readOnly)
            IconButton(
              onPressed: _deleteStamp,
              tooltip: 'Delete stamp',
              icon: Icon(Icons.delete_outline, color: muted, size: 20),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 36),
          children: [
            _HeroStamp(
              stamp: stamp,
              isDark: isDark,
              threadCount: _threadCount,
              controller: widget.controller,
            ),
            const SizedBox(height: 28),
            Text(
              stamp.locationName.toUpperCase(),
              style: TextStyle(
                color: foreground,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
                height: 1,
              ),
            ),
            const SizedBox(height: 10),
            Container(width: 48, height: 2, color: Palette.orange),
            const SizedBox(height: 28),
            _SectionLabel(label: 'LOCATION FACTS', color: muted),
            const SizedBox(height: 10),
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  _FactRow(label: 'COUNTRY', value: stamp.country, foreground: foreground, muted: muted),
                  _FactRow(label: 'CITY', value: stamp.city ?? 'Not recorded', foreground: foreground, muted: muted),
                  _FactRow(label: 'REGION', value: stamp.region ?? 'Not recorded', foreground: foreground, muted: muted),
                  _FactRow(label: 'COUNTRY CODE', value: stamp.countryCode ?? '--', foreground: foreground, muted: muted),
                  _FactRow(label: 'COORDINATES', value: _coordinates, foreground: foreground, muted: muted, showDivider: false),
                ],
              ),
            ),
            const SizedBox(height: 28),
            _SectionLabel(label: 'PHOTOS', color: muted),
            const SizedBox(height: 10),
            if (_loadingStampPhotos)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  ),
                ),
              )
            else if (_stampPhotos.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Text(
                  'No photos yet. Add up to 3 photos to any memory below.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 14,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: _stampPhotos.length,
                itemBuilder: (context, index) {
                  final photo = _stampPhotos[index];
                  final url = _stampPhotoUrls[photo.storagePath];
                  return GestureDetector(
                    onTap: url == null || url.isEmpty
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => _PhotoViewer(
                                  url: url,
                                  cacheKey: photo.storagePath,
                                ),
                              ),
                            ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: url == null || url.isEmpty
                          ? Container(
                              color: surface,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: muted,
                                size: 24,
                              ),
                            )
                          : CachedNetworkImage(
                              imageUrl: url,
                              cacheKey: photo.storagePath,
                              fit: BoxFit.cover,
                              errorWidget: (_, __, ___) => Container(
                                color: surface,
                                child: Icon(
                                  Icons.broken_image_outlined,
                                  color: muted,
                                  size: 24,
                                ),
                              ),
                              placeholder: (_, __) => Container(
                                color: surface,
                                child: Center(
                                  child: SizedBox.square(
                                    dimension: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: foreground,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 28),
            _SectionLabel(label: 'MEMORIES', color: muted),
            const SizedBox(height: 10),
            if (_loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: foreground,
                    ),
                  ),
                ),
              )
            else if (_threads.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Text(
                  'No memories written for this stamp yet.',
                  style: TextStyle(
                    color: muted,
                    fontSize: 14,
                    height: 1.6,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              )
            else
              ..._threads.map(
                (thread) => _ThreadCard(
                  thread: thread,
                  controller: widget.controller,
                  readOnly: widget.readOnly,
                  foreground: foreground,
                  muted: muted,
                  surface: surface,
                  border: border,
                  onEdit: () => _editThread(thread),
                  onDelete: () => _deleteThread(thread),
                ),
              ),
            if (!widget.readOnly) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _addMemory,
                style: OutlinedButton.styleFrom(
                  foregroundColor: foreground,
                  side: BorderSide(color: border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.add_comment_outlined, size: 18, color: Palette.orange),
                label: const Text('ADD ANOTHER MEMORY'),
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                const Icon(Icons.schedule, color: Palette.orange, size: 17),
                const SizedBox(width: 9),
                Text(
                  'STAMPED ${_formatDate(stamp.capturedAt)}',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String get _coordinates {
    if (stamp.latitude == null || stamp.longitude == null) return 'Not recorded';
    return '${stamp.latitude!.toStringAsFixed(5)}, ${stamp.longitude!.toStringAsFixed(5)}';
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _ThreadCard extends StatefulWidget {
  const _ThreadCard({
    required this.thread,
    required this.controller,
    required this.readOnly,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.border,
    required this.onEdit,
    required this.onDelete,
  });

  final StampThread thread;
  final StampController controller;
  final bool readOnly;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color border;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_ThreadCard> createState() => _ThreadCardState();
}

class _ThreadCardState extends State<_ThreadCard> {
  List<ThreadPhoto> _photos = const [];
  final Map<String, String> _photoUrls = {};
  bool _loadingPhotos = true;
  bool _addingPhoto = false;

  StampThread get thread => widget.thread;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final photos = widget.readOnly
        ? await widget.controller.friendPhotosFor(thread)
        : await widget.controller.photosFor(thread);
    final urls = <String, String>{};
    for (final photo in photos) {
      try {
        final url = await widget.controller.photoUrl(photo.storagePath);
        if (url != null && url.isNotEmpty) {
          urls[photo.storagePath] = url;
        }
      } catch (error) {
        debugPrint('Could not load photo URL: $error');
      }
    }
    if (!mounted) return;
    setState(() {
      _photos = photos;
      _photoUrls
        ..clear()
        ..addAll(urls);
      _loadingPhotos = false;
    });
  }

  Future<void> _addPhoto() async {
    if (_addingPhoto) return;
    setState(() => _addingPhoto = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      await widget.controller.addPhoto(thread, picked.path);
      if (!mounted) return;
      await _loadPhotos();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: widget.surface,
          content: Text(
            error.toString(),
            style: TextStyle(
              color: widget.foreground,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _addingPhoto = false);
    }
  }

  Future<void> _deletePhoto(ThreadPhoto photo) async {
    final foreground = widget.foreground;
    final background = widget.surface;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: background,
        title: const Text('DELETE PHOTO?'),
        content: Text(
          'Remove this photo from the memory?',
          style: TextStyle(color: foreground),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Palette.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.controller.deletePhoto(photo);
    if (!mounted) return;
    await _loadPhotos();
  }

  @override
  Widget build(BuildContext context) {
    final canAddMore = _photos.length < StampController.maxPhotosPerThread;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
      decoration: BoxDecoration(
        color: widget.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: widget.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.schedule, color: Palette.orange, size: 13),
              const SizedBox(width: 6),
              Text(
                _formatDate(thread.capturedAt),
                style: TextStyle(
                  color: widget.muted,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const Spacer(),
              if (!widget.readOnly) ...[
                IconButton(
                  onPressed: widget.onEdit,
                  tooltip: 'Edit memory',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.edit_outlined, color: widget.muted, size: 18),
                ),
                IconButton(
                  onPressed: widget.onDelete,
                  tooltip: 'Delete memory',
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_outline, color: widget.muted, size: 18),
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Text(
            thread.memory.isEmpty
                ? 'No words were saved for this visit.'
                : thread.memory,
            style: TextStyle(
              color: thread.memory.isEmpty ? widget.muted : widget.foreground,
              fontSize: 14,
              height: 1.6,
              fontStyle: thread.memory.isEmpty ? FontStyle.italic : FontStyle.normal,
            ),
          ),
          if (!_loadingPhotos && _photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _photos.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final photo = _photos[index];
                  final url = _photoUrls[photo.storagePath];
                  return GestureDetector(
                    onTap: url == null || url.isEmpty
                        ? null
                        : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => _PhotoViewer(
                                  url: url,
                                  cacheKey: photo.storagePath,
                                ),
                              ),
                            ),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: url == null || url.isEmpty
                              ? Container(
                                  width: 92,
                                  height: 92,
                                  color: widget.border.withValues(alpha: 0.4),
                                  child: Icon(
                                    Icons.broken_image_outlined,
                                    color: widget.muted,
                                    size: 28,
                                  ),
                                )
                              : CachedNetworkImage(
                                  imageUrl: url,
                                  cacheKey: photo.storagePath,
                                  width: 92,
                                  height: 92,
                                  fit: BoxFit.cover,
                                  errorWidget: (_, __, ___) => Container(
                                    width: 92,
                                    height: 92,
                                    color: widget.border
                                        .withValues(alpha: 0.4),
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      color: widget.muted,
                                      size: 28,
                                    ),
                                  ),
                                  placeholder: (_, __) => Container(
                                    width: 92,
                                    height: 92,
                                    color: widget.border
                                        .withValues(alpha: 0.4),
                                    child: const Center(
                                      child: SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Palette.orange,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                        if (!widget.readOnly)
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => _deletePhoto(photo),
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
          if (canAddMore && !widget.readOnly) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 34,
              child: TextButton.icon(
                onPressed: _addingPhoto ? null : _addPhoto,
                style: TextButton.styleFrom(
                  foregroundColor: Palette.orange,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: _addingPhoto
                    ? const SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Palette.orange,
                        ),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined, size: 16),
                label: Text(
                  '${_photos.length} / ${StampController.maxPhotosPerThread} PHOTOS',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _PhotoViewer extends StatelessWidget {
  const _PhotoViewer({required this.url, required this.cacheKey});

  final String url;
  final String cacheKey;

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).brightness == Brightness.dark
        ? Palette.bg
        : Palette.lightBg;
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: Theme.of(context).brightness == Brightness.dark
            ? Palette.white
            : Palette.darkText,
      ),
      body: Center(
        child: InteractiveViewer(
          child: CachedNetworkImage(
            imageUrl: url,
            cacheKey: cacheKey,
            fit: BoxFit.contain,
            errorWidget: (_, __, ___) => const Icon(
              Icons.broken_image_outlined,
              color: Palette.muted,
              size: 48,
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroStamp extends StatelessWidget {
  const _HeroStamp({
    required this.stamp,
    required this.isDark,
    required this.threadCount,
    required this.controller,
  });

  final Stamp stamp;
  final bool isDark;
  final int threadCount;
  final StampController controller;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? Palette.surfaceLight : Palette.lightSurfaceAlt,
          borderRadius: BorderRadius.circular(18),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFE7E5DF),
              border: Border.all(color: Palette.darkText.withValues(alpha: 0.15)),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _StampHeroArtwork(
                  region: stamp.region,
                  controller: controller,
                  fallback: Icon(
                    Icons.public,
                    color: Palette.darkText.withValues(alpha: 0.22),
                    size: 84,
                  ),
                ),
                Positioned(
                  top: 18,
                  right: 18,
                  child: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Palette.orange, width: 1.5),
                    ),
                    child: const Icon(Icons.flight, color: Palette.orange),
                  ),
                ),
                Positioned(
                  left: 18,
                  bottom: 18,
                  child: Text(
                    stamp.countryCode ?? 'SB',
                    style: const TextStyle(
                      color: Palette.orange,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 3,
                    ),
                  ),
                ),
                if (threadCount > 0)
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Palette.orange,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        threadCount.toString(),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 2.2),
      );
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    required this.foreground,
    required this.muted,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final Color foreground;
  final Color muted;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                SizedBox(
                  width: 104,
                  child: Text(label, style: TextStyle(color: muted, fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 1.2)),
                ),
                Expanded(
                  child: Text(value, textAlign: TextAlign.right, style: TextStyle(color: foreground, fontSize: 13, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          if (showDivider) Divider(height: 1, indent: 16, endIndent: 16, color: muted.withValues(alpha: 0.2)),
        ],
      );
}

class _StampHeroArtwork extends StatelessWidget {
  const _StampHeroArtwork({
    required this.region,
    required this.controller,
    required this.fallback,
  });

  final String? region;
  final StampController controller;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    if (region == null || region!.isEmpty) return Center(child: fallback);
    return FutureBuilder<Uint8List?>(
      future: controller.stampArtworkBytes(region),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            errorBuilder: (context, error, stack) => Center(child: fallback),
          );
        }
        return Center(child: fallback);
      },
    );
  }
}
