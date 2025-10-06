import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/compression_service.dart';
import '../widgets/video_details.dart';
import '../widgets/compressed_result.dart';
import '../widgets/preset_selector.dart';
import '../widgets/export_extension_picker.dart';
import '../utils/file_utils.dart';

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

  Future<void> _ensureOutputAndCompress() async {
    if (service.userChosenOutputDir == null &&
        !kIsWeb &&
        (Platform.isMacOS || Platform.isLinux || Platform.isWindows)) {
      final dir = await pickOutputDirectory();
      await service.setOutputDirectory(dir);
      if (service.userChosenOutputDir == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please choose an output folder.')),
        );
        return;
      }
    }
    await service.compress();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: service,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('Compressly Video Compressor')),
          body: ListView(
            padding: EdgeInsets.zero,
            children: [
              // Fancy header
              Container(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      cs.primary.withOpacity(0.12),
                      cs.primary.withOpacity(0.02),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: cs.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset('assets/logo.png', fit: BoxFit.cover),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Compress videos quickly',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pick, set quality, and export',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: cs.onSurface.withOpacity(0.7),
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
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
                      onPressed:
                          (service.inputFile == null || service.isCompressing)
                          ? null
                          : _ensureOutputAndCompress,
                    ),
                    const SizedBox(height: 16),
                    if (service.isCompressing)
                      LinearProgressIndicator(value: service.progress / 100.0),
                    if (service.outputInfo != null)
                      CompressedResult(info: service.outputInfo!),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
