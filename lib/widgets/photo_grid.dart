import 'dart:io';

import 'package:flutter/material.dart';

import '../data/models/cylinder_inspection.dart';

class PhotoGrid extends StatelessWidget {
  const PhotoGrid({
    super.key,
    required this.photos,
    required this.onCamera,
    required this.onGallery,
    required this.onDelete,
    required this.sectionKey,
    required this.itemKey,
  });

  final List<InspectionPhoto> photos;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  final ValueChanged<InspectionPhoto> onDelete;
  final String sectionKey;
  final String itemKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: ValueKey('photo-camera-$sectionKey-$itemKey'),
              onPressed: photos.length >= 10 ? null : onCamera,
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Camera'),
            ),
            OutlinedButton.icon(
              key: ValueKey('photo-gallery-$sectionKey-$itemKey'),
              onPressed: photos.length >= 10 ? null : onGallery,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Gallery'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (photos.isEmpty)
          Text('No photos added.', style: Theme.of(context).textTheme.bodySmall)
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final photo in photos)
                SizedBox(
                  width: 180,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              File(photo.filePath),
                              height: 95,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const SizedBox(
                                    height: 95,
                                    child: Center(
                                      child: Icon(
                                        Icons.image_not_supported_outlined,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            photo.caption,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: IconButton(
                              tooltip: 'Delete photo',
                              onPressed: () => onDelete(photo),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
