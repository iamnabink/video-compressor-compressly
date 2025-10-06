import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/compression_service.dart';
import '../utils/file_utils.dart';
import '../widgets/video_details.dart';
import '../widgets/compressed_result.dart';
import '../widgets/preset_selector.dart';
import '../widgets/export_extension_picker.dart';

class CompressionHomePage extends StatefulWidget {
  const CompressionHomePage({super.key});

  @override
  State<CompressionHomePage> createState() => _CompressionHomePageState();
}

class _CompressionHomePageState extends State<CompressionHomePage> {
  final CompressionService service = CompressionService();

  @override
  void dispose() {
    service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Video Compression')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.folder_open),
                      label: const Text('Pick Video'),
                      onPressed: service.isCompressing
                          ? null
                          : service.pickVideoFromFiles,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.videocam),
                      label: const Text('Capture'),
                      onPressed: service.isCompressing
                          ? null
                          : service.captureVideoWithCamera,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (service.inputFile != null)
                VideoDetails(file: service.inputFile!),
              const SizedBox(height: 8),
              PresetSelector(
                current: service.preset,
                onChanged: (p) => setState(() => service.preset = p),
              ),
              const SizedBox(height: 8),
              ExportExtensionPicker(
                current: service.exportExtension,
                onChanged: (ext) =>
                    setState(() => service.exportExtension = ext),
              ),
              if (!kIsWeb &&
                  (Platform.isMacOS ||
                      Platform.isLinux ||
                      Platform.isWindows)) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.folder_special),
                        label: Text(
                          service.userChosenOutputDir == null
                              ? 'Choose Output Folder'
                              : 'Folder: ${service.userChosenOutputDir!.path}',
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: service.isCompressing
                            ? null
                            : () async {
                                final dir = await pickOutputDirectory();
                                await service.setOutputDirectory(dir);
                              },
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.compress),
                label: Text(
                  service.isCompressing
                      ? 'Compressing… ${service.progress.toStringAsFixed(0)}%'
                      : 'Compress',
                ),
                onPressed: (service.inputFile == null || service.isCompressing)
                    ? null
                    : service.compress,
              ),
              const SizedBox(height: 16),
              if (service.isCompressing)
                LinearProgressIndicator(value: service.progress / 100.0),
              if (service.outputInfo != null)
                CompressedResult(info: service.outputInfo!),
            ],
          ),
        );
      },
    );
  }
}
