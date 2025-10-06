import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';
import 'package:open_file/open_file.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VideoCompressionApp());
}

// Opens/reveals a file location across platforms
Future<void> revealInFileManager(String path) async {
  try {
    if (kIsWeb) return;
    if (Platform.isMacOS) {
      await Process.run('open', ['-R', path]);
      return;
    }
    if (Platform.isWindows) {
      await Process.run('explorer', ['/select,', path]);
      return;
    }
    if (Platform.isLinux) {
      final dir = File(path).parent.path;
      await Process.run('xdg-open', [dir]);
      return;
    }
    // Mobile platforms: open the file itself
    await OpenFile.open(path);
  } catch (_) {
    // fallback: try open file
    await OpenFile.open(path);
  }
}

class VideoCompressionApp extends StatelessWidget {
  const VideoCompressionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Video Compression',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const CompressionHomePage(),
    );
  }
}

enum QualityPreset {
  standardLossy,
  highSmall,
  highMedium,
  highLarge,
  custom,
  socialMedia,
}

class CompressionHomePageState extends ChangeNotifier {
  File? inputFile;
  MediaInfo? compressedInfo;
  bool isCompressing = false;
  double progress = 0.0;

  QualityPreset preset = QualityPreset.standardLossy;

  String exportExtension = '.mp4';

  Directory? userChosenOutputDir; // desktop: user-selected dir

  VideoQuality _mapToVideoQuality(QualityPreset p) {
    switch (p) {
      case QualityPreset.standardLossy:
        return VideoQuality.LowQuality; // approx ~SD
      case QualityPreset.highSmall:
        return VideoQuality.Res640x480Quality;
      case QualityPreset.highMedium:
        return VideoQuality.Res960x540Quality;
      case QualityPreset.highLarge:
        return VideoQuality.Res1280x720Quality;
      case QualityPreset.socialMedia:
        return VideoQuality.Res640x480Quality; // smaller for social platforms
      case QualityPreset.custom:
        return VideoQuality.DefaultQuality; // best-effort
    }
  }

  Future<void> pickVideoFromFiles() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.video);
    if (result != null && result.files.single.path != null) {
      inputFile = File(result.files.single.path!);
      notifyListeners();
    }
  }

  Future<void> captureVideoWithCamera() async {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(
      source: ImageSource.camera,
      maxDuration: const Duration(minutes: 5),
    );
    if (picked != null) {
      inputFile = File(picked.path);
      notifyListeners();
    }
  }

  Future<void> chooseOutputDirectory() async {
    if (kIsWeb) return;
    if (!(Platform.isMacOS || Platform.isLinux || Platform.isWindows)) return;
    final res = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Choose output folder',
    );
    if (res != null) {
      final dir = Directory(res);
      if (await dir.exists()) {
        userChosenOutputDir = dir;
        notifyListeners();
      }
    }
  }

  Future<void> compress() async {
    if (inputFile == null) return;

    await VideoCompress.setLogLevel(0);

    isCompressing = true;
    progress = 0;
    compressedInfo = null;
    notifyListeners();

    final subscription = VideoCompress.compressProgress$.subscribe((p) {
      progress = p;
      notifyListeners();
    });

    try {
      final quality = _mapToVideoQuality(preset);

      final MediaInfo? info = await VideoCompress.compressVideo(
        inputFile!.path,
        quality: quality,
        deleteOrigin: false,
        includeAudio: true,
      );

      if (info != null && info.path != null) {
        final File outFile = await _moveToExportWithExtension(File(info.path!));
        // reflect copied path and updated size
        final int size = await outFile.length();
        compressedInfo = MediaInfo(
          path: outFile.path,
          duration: info.duration,
          orientation: info.orientation,
          width: info.width,
          height: info.height,
          filesize: size,
        );
      }
    } finally {
      subscription.unsubscribe();
      isCompressing = false;
      notifyListeners();
    }
  }

  Future<File> _moveToExportWithExtension(File file) async {
    final Directory baseDir = await _getExportBaseDir();
    if (!await baseDir.exists()) await baseDir.create(recursive: true);

    final String baseName = file.uri.pathSegments.last.split('.').first;
    final String targetPath =
        '${baseDir.path}/$baseName${exportExtension.startsWith('.') ? exportExtension : '.$exportExtension'}';

    if (file.path != targetPath) {
      final out = await file.copy(targetPath);
      try {
        await file.delete();
      } catch (_) {}
      return out;
    }
    return file;
  }

  Future<Directory> _getExportBaseDir() async {
    if (kIsWeb) {
      throw UnsupportedError('Web not supported');
    }
    if (userChosenOutputDir != null) return userChosenOutputDir!;
    if (Platform.isAndroid || Platform.isIOS) {
      return await getApplicationDocumentsDirectory();
    }
    // On desktop, default to Downloads if allowed; else Documents
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null) return downloads;
    } catch (_) {}
    return await getApplicationDocumentsDirectory();
  }
}

class CompressionHomePage extends StatefulWidget {
  const CompressionHomePage({super.key});

  @override
  State<CompressionHomePage> createState() => _CompressionHomePageState();
}

class _CompressionHomePageState extends State<CompressionHomePage> {
  final CompressionHomePageState state = CompressionHomePageState();

  @override
  void dispose() {
    VideoCompress.cancelCompression();
    VideoCompress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: state,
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
                      onPressed: state.isCompressing
                          ? null
                          : state.pickVideoFromFiles,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.videocam),
                      label: const Text('Capture'),
                      onPressed: state.isCompressing
                          ? null
                          : state.captureVideoWithCamera,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (state.inputFile != null)
                _VideoDetails(file: state.inputFile!),
              const SizedBox(height: 8),
              _PresetSelector(
                current: state.preset,
                onChanged: (p) => setState(() => state.preset = p),
              ),
              const SizedBox(height: 8),
              _ExportExtensionPicker(
                current: state.exportExtension,
                onChanged: (ext) => setState(() => state.exportExtension = ext),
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
                          state.userChosenOutputDir == null
                              ? 'Choose Output Folder'
                              : 'Folder: ${state.userChosenOutputDir!.path}',
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: state.isCompressing
                            ? null
                            : state.chooseOutputDirectory,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.compress),
                label: Text(
                  state.isCompressing
                      ? 'Compressing… ${state.progress.toStringAsFixed(0)}%'
                      : 'Compress',
                ),
                onPressed: (state.inputFile == null || state.isCompressing)
                    ? null
                    : state.compress,
              ),
              const SizedBox(height: 16),
              if (state.isCompressing)
                LinearProgressIndicator(value: state.progress / 100.0),
              if (state.compressedInfo != null)
                _CompressedResult(info: state.compressedInfo!),
            ],
          ),
        );
      },
    );
  }
}

class _VideoDetails extends StatelessWidget {
  const _VideoDetails({required this.file});
  final File file;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Source: ${file.path}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Size: ${(file.lengthSync() / (1024 * 1024)).toStringAsFixed(2)} MB',
            ),
          ],
        ),
      ),
    );
  }
}

class _CompressedResult extends StatelessWidget {
  const _CompressedResult({required this.info});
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

class _PresetSelector extends StatelessWidget {
  const _PresetSelector({required this.current, required this.onChanged});
  final QualityPreset current;
  final ValueChanged<QualityPreset> onChanged;
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quality Preset',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _presetChip(
              context,
              QualityPreset.standardLossy,
              'Standard (Lossy) – SD-ish',
            ),
            _presetChip(
              context,
              QualityPreset.highSmall,
              'High Small – 640×480',
            ),
            _presetChip(
              context,
              QualityPreset.highMedium,
              'High Medium – 960×540',
            ),
            _presetChip(
              context,
              QualityPreset.highLarge,
              'High Large – 1280×720',
            ),
            _presetChip(
              context,
              QualityPreset.socialMedia,
              'Social Media (Smaller)',
            ),
            _presetChip(
              context,
              QualityPreset.custom,
              'Custom (DefaultQuality)',
            ),
          ],
        ),
      ],
    );
  }

  Widget _presetChip(BuildContext context, QualityPreset p, String label) {
    final bool selected = p == current;
    return ChoiceChip(
      label: Text(label, textAlign: TextAlign.center),
      selected: selected,
      onSelected: (_) => onChanged(p),
    );
  }
}

class _ExportExtensionPicker extends StatelessWidget {
  const _ExportExtensionPicker({
    required this.current,
    required this.onChanged,
  });
  final String current;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    const extensions = ['.mp4', '.mov', '.mkv', '.webm'];
    return Row(
      children: [
        const Text('Export:'),
        const SizedBox(width: 8),
        DropdownButton<String>(
          value: current,
          items: extensions
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      ],
    );
  }
}
