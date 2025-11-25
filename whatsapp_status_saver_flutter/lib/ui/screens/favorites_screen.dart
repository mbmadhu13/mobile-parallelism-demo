import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/status_item.dart';
import '../../providers/selection_providers.dart';
import '../../providers/status_providers.dart';
import '../widgets/status_grid_item.dart';
import 'preview_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesIds = ref.watch(favoritesProvider);
    final statusesAsync = ref.watch(statusesProvider);
    final savedAsync = ref.watch(savedStatusesProvider);
    final selected = ref.watch(favoritesSelectionProvider);
    final isSelecting = selected.isNotEmpty;

    final favorites = <String, StatusItem>{};

    statusesAsync.whenData((items) {
      for (final item in items) {
        if (favoritesIds.contains(item.id)) {
          favorites[item.id] = item.copyWith(isFavorite: true);
        }
      }
    });

    savedAsync.whenData((items) {
      for (final item in items) {
        if (favoritesIds.contains(item.id)) {
          favorites[item.id] = item.copyWith(isFavorite: true, isSaved: true);
        }
      }
    });

    final favoriteItems = favorites.values.toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: Text(isSelecting
            ? '${selected.length} selected'
            : 'Favorites'),
        leading: isSelecting
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => ref
                    .read(favoritesSelectionProvider.notifier)
                    .clear(),
              )
            : null,
        actions: [
          if (isSelecting)
            IconButton(
              icon: const Icon(Icons.ios_share),
              tooltip: 'Share selected',
              onPressed: () async {
                final shareService = ref.read(shareServiceProvider);
                final itemsToShare = favoriteItems
                    .where((e) => selected.contains(e.id))
                    .toList();
                await shareService.shareMultiple(itemsToShare);
              },
            ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (statusesAsync.isLoading || savedAsync.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (favoriteItems.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No favorites yet.\nMark any status as favorite to see it here.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: favoriteItems.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemBuilder: (context, index) {
              final item = favoriteItems[index];
              final isSelected = selected.contains(item.id);

              return StatusGridItem(
                item: item,
                showSelection: isSelecting,
                isSelected: isSelected,
                onTap: () {
                  if (isSelecting) {
                    ref
                        .read(favoritesSelectionProvider.notifier)
                        .toggle(item.id);
                  } else {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PreviewScreen(
                          items: favoriteItems,
                          initialIndex: index,
                          fromSaved: item.isSaved,
                        ),
                      ),
                    );
                  }
                },
                onLongPress: () {
                  ref
                      .read(favoritesSelectionProvider.notifier)
                      .toggle(item.id);
                },
                onToggleFavorite: () async {
                  await ref
                      .read(favoritesProvider.notifier)
                      .toggleFavorite(item.id);
                  final favoritesIdsUpdated =
                      ref.read(favoritesProvider);
                  ref
                      .read(statusesProvider.notifier)
                      .applyFavorites(favoritesIdsUpdated);
                  ref
                      .read(savedStatusesProvider.notifier)
                      .applyFavorites(favoritesIdsUpdated);
                },
              );
            },
          );
        },
      ),
    );
  }
}