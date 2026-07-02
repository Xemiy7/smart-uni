import 'dart:typed_data';

Future<Map<String, dynamic>> copyFileToDisk({
  required String id,
  required String ext,
  required String sourcePath,
  required String title,
  required String originalName,
}) {
  throw UnsupportedError('copyFileToDisk is not supported on web');
}

Future<Map<String, dynamic>> saveBytesToDisk({
  required String id,
  required String ext,
  required Uint8List bytes,
  required String title,
  required String originalName,
}) {
  throw UnsupportedError('saveBytesToDisk is not supported on web');
}

Future<void> deleteFromDisk(Map<String, dynamic> entry) async {}
