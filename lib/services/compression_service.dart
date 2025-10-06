import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_compress/video_compress.dart';
import 'package:gallery_saver_plus/gallery_saver.dart';

class CompressionService extends ChangeNotifier {
  File? inputFile;
  MediaInfo? outputInfo;
  bool isCompressing = false;
  double progress = 0.0;

  QualityPreset preset = QualityPreset.standardLossy;
  String exportExtension = '.mp4';
  Directory? userChosenOutputDir;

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

  Future<void> setOutputDirectory(Directory? dir) async {
    userChosenOutputDir = dir;
    notifyListeners();
  }

  Future<void> compress() async {
    if (inputFile == null) return;

    await VideoCompress.setLogLevel(0);

    isCompressing = true;
    progress = 0;
    outputInfo = null;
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
        final int size = await outFile.length();
        outputInfo = MediaInfo(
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

  VideoQuality _mapToVideoQuality(QualityPreset p) {
    switch (p) {
      case QualityPreset.standardLossy:
        return VideoQuality.LowQuality;
      case QualityPreset.highSmall:
        return VideoQuality.Res640x480Quality;
      case QualityPreset.highMedium:
        return VideoQuality.Res960x540Quality;
      case QualityPreset.highLarge:
        return VideoQuality.Res1280x720Quality;
      case QualityPreset.socialMedia:
        return VideoQuality.Res640x480Quality;
      case QualityPreset.custom:
        return VideoQuality.DefaultQuality;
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
      // On mobile, also save to system Photos/Gallery
      if (Platform.isAndroid || Platform.isIOS) {
        try {
          await GallerySaver.saveVideo(out.path, albumName: 'Compressed');
        } catch (_) {}
      }
      return out;
    }
    // On mobile, still attempt to add to gallery (in case already at target)
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        await GallerySaver.saveVideo(file.path, albumName: 'Compressed');
      } catch (_) {}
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
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null) return downloads;
    } catch (_) {}
    return await getApplicationDocumentsDirectory();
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
