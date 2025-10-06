import 'package:flutter/material.dart';
import 'package:video_compress/video_compress.dart';

import '../utils/file_utils.dart';

class CompressedResult extends StatelessWidget {
  const CompressedResult({super.key, required this.info});
  final MediaInfo info;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Output: ${info.path}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (info.filesize != null)
              Text(
                'Size: ${(info.filesize! / (1024 * 1024)).toStringAsFixed(2)} MB',
              ),
            if (info.width != null && info.height != null)
              Text('Resolution: ${info.width} × ${info.height}'),
            Row(
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Show in folder'),
                  onPressed: () async {
                    if (info.path != null) {
                      await revealInFileManager(info.path!);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('No file path available')),
                      );
                    }
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
