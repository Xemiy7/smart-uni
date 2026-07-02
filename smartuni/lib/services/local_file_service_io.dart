import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<Map<String, dynamic>> copyFileToDisk({
  required String id,
  required String ext,
  required String sourcePath,
  required String title,
  required String originalName,
}) async {
  final base = await _storageDir();
  final savedName = '$id$ext';
  final targetPath = '$base/$savedName';
  await File(sourcePath).copy(targetPath);
  return {
    'id': id,
    'title': title.trim(),
    'file_name': savedName,
    'original_name': originalName,
    'path': targetPath,
    'saved_at': DateTime.now().toIso8601String(),
  };
}

Future<Map<String, dynamic>> saveBytesToDisk({
  required String id,
  required String ext,
  required Uint8List bytes,
  required String title,
  required String originalName,
}) async {
  final base = await _storageDir();
  final savedName = '$id$ext';
  final targetPath = '$base/$savedName';
  await File(targetPath).writeAsBytes(bytes);
  return {
    'id': id,
    'title': title.trim(),
    'file_name': savedName,
    'original_name': originalName,
    'path': targetPath,
    'saved_at': DateTime.now().toIso8601String(),
  };
}

Future<void> deleteFromDisk(Map<String, dynamic> entry) async {
  final path = entry['path']?.toString() ?? '';
  if (path.isEmpty) return;
  final file = File(path);
  if (await file.exists()) await file.delete();
}

Future<String> _storageDir() async {
  final base = await getApplicationDocumentsDirectory();
  final dir = Directory('${base.path}/smartuni_files');
  if (!await dir.exists()) {
    await dir.create(recursive: true);
  }
  return dir.path;
}
