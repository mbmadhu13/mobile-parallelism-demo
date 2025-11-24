import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photo_view/photo_view.dart';
import 'package:video_player/video_player.dart';

import '../../models/status_item.dart';
import '../../providers/status_providers.dart';
import '../../services/share_service.dart';

class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({
    super.key,
    required this.items,
    required this.initialIndex,
    required this.fromSaved,
  });

  final List<StatusItem> items;
  final int initialIndex;
  final bool fromSaved;

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  StatusItem get _currentItem => widget.items[_currentIndex];

  Future<void> _toggleFavorite(StatusItem item) async {
    await ref.read(favoritesProvider.notifier).toggleFavorite(item.id);
    final favorites = ref.read(favoritesProvider);
    ref.read(statusesProvider.notifier).applyFavorites(favorites);
    ref.read(savedStatusesProvider.notifier).applyFavorites(favorites);
  }

  Future<void> _saveCurrent(BuildContext context) async {
    final statusService = ref.read(statusServiceProvider);
    final item = _currentItem;

    if (item.isSaved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Status already saved')),
      );
      return;
    }

    final savedPath = await statusService.saveStatus(item);
    if (savedPath == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to save status')),
      );
      return;
    }

    await ref.read(savedStatusesProvider.notifier).refresh();
    await ref.read(statusesProvider.notifier).refresh();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Status saved successfully')),
    );
  }

  Future<void> _deleteCurrent(BuildContext context) async {
    final item = _currentItem;
    if (!item.isSaved) return;

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Delete status'),
            content: const Text(
              'Delete this saved status permanently?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed) return;

    final statusService = ref.read(statusServiceProvider);
    await statusService.deleteSaved(item);
    await ref.read(savedStatusesProvider.notifier).refresh();
    await ref.read(statusesProvider.notifier).refresh();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Saved status deleted')),
    );
  }

  Future<void> _shareCurrent() async {
    final shareService = ref.read(shareServiceProvider);
    await shareService.shareSingle(_currentItem);
  }

  @override
  Widget build(BuildContext context) {
    final item = _currentItem;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          '${_currentIndex + 1} / ${widget.items.length}',
        ),
        actions: [
          IconButton(
            icon: Icon(
              item.isFavorite ? Icons.favorite : Icons.favorite_border,
            ),
            onPressed: () => _toggleFavorite(item),
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.items.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          final status = widget.items[index];
          return Center(
            child: status.isImage
                ? _ImagePreview(item: status)
                : _VideoPreview(item: status),
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              IconButton(
                tooltip: item.isSaved ? 'Saved' : 'Save',
                onPressed: item.isSaved
                    ? null
                    : () => _saveCurrent(context),
                icon: Icon(
                  item.isSaved
                      ? Icons.bookmark
                      : Icons.bookmark_add_outlined,
                  color: item.isSaved
                      ? Theme.of(context).colorScheme.secondary
                      : Colors.white,
                ),
              ),
              IconButton(
                tooltip: 'Share',
                onPressed: _shareCurrent,
                icon: const Icon(
                  Icons.ios_share,
                  color: Colors.white,
                ),
              ),
              IconButton(
                tooltip: 'Delete (saved)',
                onPressed:
                    item.isSaved ? () => _deleteCurrent(context) : null,
                icon: Icon(
                  Icons.delete_outline,
                  color: item.isSaved ? Colors.redAccent : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImagePreview extends StatelessWidget {
  const _ImagePreview({required this.item});

  final StatusItem item;

  @override
  Widget build(BuildContext context) {
    final file = File(item.displayPath);

    if (!file.existsSync()) {
      return const Center(
        child: Text(
          'Image not found',
          style: TextStyle(color: Colors.white),
        ),
      );
    }

    return Hero(
      tag: item.id,
      child: PhotoView(
        imageProvider: FileImage(file),
        backgroundDecoration:
            const BoxDecoration(color: Colors.black),
      ),
    );
  }
}

class _VideoPreview extends StatefulWidget {
  const _VideoPreview({required this.item});

  final StatusItem item;

  @override
  State<_VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<_VideoPreview> {
  VideoPlayerController? _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    final file = File(widget.item.displayPath);
    if (file.existsSync()) {
      _controller = VideoPlayerController.file(file)
        ..initialize().then((_) {
          if (mounted) {
            setState(() {
              _initialized = true;
            });
          }
        });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (_controller == null) return;
    setState(() {
      if (_controller!.value.isPlaying) {
        _controller!.pause();
      } else {
        _controller!.play();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (controller == null || !_initialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return Hero(
      tag: widget.item.id,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
          GestureDetector(
            onTap: _togglePlayPause,
            child: Container(
              color: Colors.black26,
              alignment: Alignment.center,
              child: Icon(
                controller.value.isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                size: 64,
                color: Colors.white,
              ),
            ),
          ),
          Positioned(
            bottom: 16,
            left: 16,
            right: 16,
            child: _VideoProgressBar(controller: controller),
          ),
        ],
      ),
    );
  }
}

class _VideoProgressBar extends StatefulWidget {
  const _VideoProgressBar({required this.controller});

  final VideoPlayerController controller;

  @override
  State<_VideoProgressBar> createState() => _VideoProgressBarState();
}

class _VideoProgressBarState extends State<_VideoProgressBar> {
  late VideoPlayerController _controller;
  late VoidCallback _listener;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller;
    _listener = () {
      if (mounted) {
        setState(() {});
      }
    };
    _controller.addListener(_listener);
  }

  @override
  void dispose() {
    _controller.removeListener(_listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = _controller.value.position;
    final duration = _controller.value.duration;
    final totalSeconds =
        duration.inMilliseconds == 0 ? 1 : duration.inSeconds;
    final currentSeconds = position.inSeconds.clamp(0, totalSeconds);

    return Column(
      children: [
        Slider(
          value: currentSeconds.toDouble(),
          max: totalSeconds.toDouble(),
          onChanged: (value) {
            _controller.seekTo(Duration(seconds: value.toInt()));
          },
        ),
        Text(
          '${_formatDuration(position)} / ${_formatDuration(duration)}',
          style: const TextStyle(color: Colors.white, fontSize: 12),
        ),
      ],
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}