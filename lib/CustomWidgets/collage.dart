import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

class Collage extends StatelessWidget {
  final bool showGrid;
  final List imageList;
  final String placeholderImage;
  final double borderRadius;
  const Collage({
    super.key,
    this.borderRadius = 10.0,
    required this.showGrid,
    required this.imageList,
    required this.placeholderImage,
  });

  String? _extractUrl(dynamic entry) {
    if (entry == null) return null;
    if (entry is Map && entry['image'] != null) {
      return entry['image'].toString().replaceAll('http:', 'https:');
    }
    if (entry is String && entry.isNotEmpty) {
      return entry.replaceAll('http:', 'https:');
    }
    return null;
  }

  Widget _buildImage(dynamic entry) {
    final url = _extractUrl(entry);
    if (url == null || url.isEmpty) {
      return Image(
        fit: BoxFit.cover,
        image: AssetImage(placeholderImage),
      );
    }
    if (url.startsWith('file:')) {
      return Image.file(
        File(Uri.parse(url).toFilePath()),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image(
          fit: BoxFit.cover,
          image: AssetImage(placeholderImage),
        ),
      );
    }
    return CachedNetworkImage(
      fit: BoxFit.cover,
      errorWidget: (context, _, __) => Image(
        fit: BoxFit.cover,
        image: AssetImage(placeholderImage),
      ),
      imageUrl: url,
      placeholder: (context, _) => Image(
        fit: BoxFit.cover,
        image: AssetImage(placeholderImage),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final safeList = imageList.where((e) => e != null).toList();
    if (safeList.isEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: SizedBox.square(
          dimension: 48,
          child: Image(
            fit: BoxFit.cover,
            image: AssetImage(placeholderImage),
          ),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox.square(
        dimension: 48,
        child: showGrid && safeList.length >= 4
            ? GridView.count(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                children: safeList.take(4).map(_buildImage).toList(),
              )
            : _buildImage(safeList.first),
      ),
    );
  }
}

class OfflineCollage extends StatelessWidget {
  final List imageList;
  final String placeholderImage;
  final bool showGrid;
  const OfflineCollage({
    super.key,
    required this.showGrid,
    required this.imageList,
    required this.placeholderImage,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(horizontal: 8.0),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10.0),
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox.square(
        dimension: 48,
        child: showGrid && imageList.length >= 4
            ? GridView.count(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                children: imageList.take(4).map((image) {
                  if (image == null) {
                    return Image(
                      fit: BoxFit.cover,
                      image: AssetImage(placeholderImage),
                    );
                  }
                  final path =
                      image is Map ? image['image']?.toString() : '$image';
                  if (path == null || path.isEmpty) {
                    return Image(
                      fit: BoxFit.cover,
                      image: AssetImage(placeholderImage),
                    );
                  }
                  return Image(
                    fit: BoxFit.cover,
                    image: FileImage(File(path)),
                    errorBuilder: (context, _, __) => Image(
                      fit: BoxFit.cover,
                      image: AssetImage(placeholderImage),
                    ),
                  );
                }).toList(),
              )
            : Image(
                fit: BoxFit.cover,
                image: AssetImage(placeholderImage),
              ),
      ),
    );
  }
}
