import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/status_item.dart';
import '../../providers/selection_providers.dart';
import '../../providers/status_providers.dart';
import '../widgets/status_grid_item.dart';
import 'preview_screen.dart';

enum SavedFilter {
  all,
  images,
  videos,
}

class SavedScreen extends ConsumerStatefulWidget {
  const SavedScreen({super.key});

  @override
  ConsumerState<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends ConsumerState<SavedScreen> {
  SavedFilter _filter = SavedFilter.all;

  Future<void> _onRefresh() async {
    await ref.read(savedStatusesProvider.notifier).refresh();
  }

  List<StatusItem> _applyFilter(List<StatusItem> items) {
    switch (_filter) {
      case SavedFilter.images:
        return items.where((e) => e.isImage).toList(growable: false);
      case SavedFilter.videos:
        return items.where((e) => e.isVideo).toList(growable: false);
      case SavedFilter.all:
      default:
        return items;
    }
  }

  @override
  Widget build(BuildContext context) {
    final asyncSaved = ref.watch(savedStatusesProvider);
    final selected = ref.watch(savedSelectionProvider);
    final isSelecting = selected.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isSelecting ? '${selected.length} selected' : 'Saved Statuses',
        ),
        leading: isSelecting
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => ref
                    .read(savedSelectionProvider.notifier)
                    .clear(),
              )
            : null,
        actions: [
          if (isSelecting) ...[
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: 'Share selected',
              onPressed: () async {
                final items = asyncSaved.maybeWhen(
                  data: (value) => value,
                  orElse: () => <StatusItem>[],
                );
                final filtered = _applyFilter(items);
                final itemsToShare = filtered
                    .where((e) => selected.contains(e.id))
                    .toList();
                final shareService = ref.read(shareServiceProvider);
                await shareService.shareMultiple(itemsToShare);
              },
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete selected',
              onPressed: () async {
                final items = asyncSaved.maybeWhen(
                  data: (value) => value,
                  orElse: () => <StatusItem>[],
                );
                final filtered = _applyFilter(items);
                final toDelete = filtered
                    .where((e) => selected.contains(e.id))
                    .toList();
                if (toDelete.isEmpty) return;

                final confirmed = await showDialog<bool>(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Delete statuses'),
                        content: Text(
                          'Delete ${toDelete.length} saved status'
                          '${toDelete.length > 1 ? 'es' : ''} permanently?',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context).pop(false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(context).pop(true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    ) ??
                    false;

                if (!confirmed) return;

                final statusService = ref.read(statusServiceProvider);
                await statusService.deleteSavedBulk(toDelete);
                ref.read(savedSelectionProvider.notifier).clear();
                await ref.read(savedStatusesProvider.notifier).refresh();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Saved statuses deleted'),
                    ),
                  );
                }
              },
            ),
          ],
        ],
      ),
      body: asyncSaved.when(
        data: (items) {
          final filtered = _applyFilter(items);

          return Column(
            children: [
              _FilterChips(
                current: _filter,
                onChanged: (value) {
                  setState(() {
                    _filter = value;
                  });
                },
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: filtered.isEmpty
                      ? ListView(
                          children: const [
                            SizedBox(height: 80),
                            Center(
                              child: Padding(
                                padding: EdgeInsets.all(24),
                                child: Text(
                                  'No saved statuses yet.\n'
                                  'Save a status from the Home tab to see it here.',
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ],
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: filtered.length,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            final isSelected = selected.contains(item.id);

                            return StatusGridItem(
                              item: item,
                              showSelection: isSelecting,
                              isSelected: isSelected,
                              onTap: () {
                                if (isSelecting) {
                                  ref
                                      .read(savedSelectionProvider.notifier)
                                      .toggle(item.id);
                                } else {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PreviewScreen(
                                        items: filtered,
                                        initialIndex: index,
                                        fromSaved: true,
                                      ),
                                    ),
                                  );
                                }
                              },
                              onLongPress: () {
                                ref
                                    .read(
                                        savedSelectionProvider.notifier)
                                    .toggle(item.id);
                              },
                              onToggleFavorite: () async {
                                await ref
                                    .read(favoritesProvider.notifier)
                                    .toggleFavorite(item.id);
                                final favorites =
                                    ref.read(favoritesProvider);
                                ref
                                    .read(statusesProvider.notifier)
                                    .applyFavorites(favorites);
                                ref
                                    .read(savedStatusesProvider.notifier)
                                    .applyFavorites(favorites);
                              },
                            );
                          },
                        ),
                ),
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
    );
  }
}

class _FilterChips extends StatelessWidget {
  const _FilterChips({
    required this.current,
    required this.onChanged,
  });

  final SavedFilter current;
  final ValueChanged<SavedFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: current == SavedFilter.all,
            onSelected: (_) => onChanged(SavedFilter.all),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Images'),
            selected: current == SavedFilter.images,
            onSelected: (_) => onChanged(SavedFilter.images),
          ),
          const SizedBox(width: 8),
          ChoiceChip(
            label: const Text('Videos'),
            selected: current == SavedFilter.videos,
            onSelected: (_) => onChanged(SavedFilter.videos),
          ),
        ],
      ),
    );
  }
}