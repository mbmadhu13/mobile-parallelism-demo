import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/status_item.dart';
import '../../providers/settings_providers.dart';
import '../../providers/status_providers.dart';
import '../widgets/status_grid_item.dart';
import 'direct_message_screen.dart';

class StatusesScreen extends ConsumerStatefulWidget {
  const StatusesScreen({super.key});

  @override
  ConsumerState<StatusesScreen> createState() => _StatusesScreenState();
}

class _StatusesScreenState extends ConsumerState<StatusesScreen> {
  @override
  void initState() {
    super.initState();
    // Initial load with respect to auto-save setting.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final autoSave = ref.read(settingsProvider).autoSaveEnabled;
      ref.read(statusesProvider.notifier).refresh(autoSave: autoSave);
      ref.read(savedStatusesProvider.notifier).refresh();
    });
  }

  Future<void> _onRefresh() async {
    final autoSave = ref.read(settingsProvider).autoSaveEnabled;
    await ref.read(statusesProvider.notifier).refresh(autoSave: autoSave);
    await ref.read(savedStatusesProvider.notifier).refresh();
  }

  void _openDirectMessage() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const DirectMessageScreen(),
      ),
    );
  }

  void _openPreview(List<StatusItem> items, int index) {
    Navigator.of(context).pushNamed(
      '/preview',
      arguments: {
        'items': items,
        'index': index,
        'fromSaved': false,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusesAsync = ref.watch(statusesProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Statuses'),
          actions: [
            IconButton(
              onPressed: _onRefresh,
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
            ),
            IconButton(
              onPressed: _openDirectMessage,
              icon: const Icon(Icons.chat),
              tooltip: 'Direct Message',
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'All'),
              Tab(text: 'Images'),
              Tab(text: 'Videos'),
            ],
          ),
        ),
        body: statusesAsync.when(
          data: (items) {
            final images =
                items.where((e) => e.isImage).toList(growable: false);
            final videos =
                items.where((e) => e.isVideo).toList(growable: false);

            return TabBarView(
              children: [
                _StatusGridTab(
                  items: items,
                  onRefresh: _onRefresh,
                  onOpenPreview: _openPreview,
                ),
                _StatusGridTab(
                  items: images,
                  onRefresh: _onRefresh,
                  onOpenPreview: _openPreview,
                ),
                _StatusGridTab(
                  items: videos,
                  onRefresh: _onRefresh,
                  onOpenPreview: _openPreview,
                ),
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(),
          ),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                '$err',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusGridTab extends ConsumerWidget {
  const _StatusGridTab({
    required this.items,
    required this.onRefresh,
    required this.onOpenPreview,
  });

  final List<StatusItem> items;
  final Future<void> Function() onRefresh;
  final void Function(List<StatusItem> items, int index) onOpenPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: const [
            SizedBox(height: 80),
            Center(
              child: Text('No statuses found.\nPull down to refresh.'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: GridView.builder(
        padding: const EdgeInsets.all(8),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemBuilder: (context, index) {
          final item = items[index];
          return StatusGridItem(
            item: item,
            onTap: () => onOpenPreview(items, index),
            onLongPress: () => onOpenPreview(items, index),
            onToggleFavorite: () async {
              await ref
                  .read(favoritesProvider.notifier)
                  .toggleFavorite(item.id);
              final favorites = ref.read(favoritesProvider);
              ref.read(statusesProvider.notifier).applyFavorites(favorites);
              ref.read(savedStatusesProvider.notifier).applyFavorites(favorites);
            },
          );
        },
      ),
    );
  }
}