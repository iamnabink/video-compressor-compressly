import 'dart:io';

import 'package:flutter/material.dart';

class VideoDetails extends StatelessWidget {
  const VideoDetails({super.key, required this.file});
  final File file;

  @override
  Widget build(BuildContext context) {
    final String name = file.uri.pathSegments.isNotEmpty
        ? file.uri.pathSegments.last
        : file.path;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Source: $name', maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              'Size: ${(file.lengthSync() / (1024 * 1024)).toStringAsFixed(2)} MB',
            ),
          ],
        ),
      ),
    );
  }
}
