import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:open_file/open_file.dart';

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
    await OpenFile.open(path);
  } catch (_) {
    await OpenFile.open(path);
  }
}

Future<Directory?> pickOutputDirectory() async {
  if (kIsWeb) return null;
  if (!(Platform.isMacOS || Platform.isLinux || Platform.isWindows))
    return null;
  final res = await FilePicker.platform.getDirectoryPath(
    dialogTitle: 'Choose output folder',
  );
  if (res == null) return null;
  final dir = Directory(res);
  return await dir.exists() ? dir : null;
}
