import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/status_item.dart';

class StatusGridItem extends StatelessWidget {
  const StatusGridItem({
    super.key,
    required this.item,
    required this.onTap,
    this.onLongPress,
    this.onToggleFavorite,
    this.isSelected = false,
    this.showSelection = false,
  });

  final StatusItem item;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onToggleFavorite;
  final bool isSelected;
  final bool showSelection;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(16);

    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Hero(
        tag: item.id,
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildThumbnail(),
              if (item.isVideo)
                Align(
                  alignment: Alignment.bottomRight,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.play_arrow,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: GestureDetector(
                  onTap: onToggleFavorite,
                  behavior: HitTestBehavior.translucent,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      item.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: item.isFavorite ? Colors.redAccent : Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
              if (showSelection)
                Positioned(
                  top: 6,
                  left: 6,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Checkbox(
                      value: isSelected,
                      onChanged: (_) => onLongPress?.call(),
                      checkColor: Colors.white,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    final file = File(item.displayPath);

    Widget image;
    if (file.existsSync()) {
      image = Image.file(
        file,
        fit: BoxFit.cover,
      );
    } else {
      image = Container(
        color: Colors.grey.shade300,
        alignment: Alignment.center,
        child: const Icon(Icons.broken_image),
      );
    }

    return ColoredBox(
      color: Colors.black12,
      child: image,
    );
  }
}