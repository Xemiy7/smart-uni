import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_file_service_stub.dart'
    if (dart.library.io) 'local_file_service_io.dart' as platform;

class LocalFileService {
  LocalFileService._();

  static const _indexKey = 'smartuni_saved_files';

  static Future<List<Map<String, dynamic>>> listFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_indexKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static Future<void> _saveIndex(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_indexKey, jsonEncode(items));
  }

  static Future<Map<String, dynamic>> saveFile({
    String? sourcePath,
    Uint8List? bytes,
    required String title,
    required String originalName,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final ext = originalName.contains('.')
        ? '.${originalName.split('.').last.toLowerCase()}'
        : '';

    Map<String, dynamic> entry;

    if (kIsWeb) {
      if (bytes == null || bytes.isEmpty) {
        throw Exception('Could not read the selected file on web.');
      }
      entry = {
        'id': id,
        'title': title.trim(),
        'file_name': '$id$ext',
        'original_name': originalName,
        'path': '',
        'web_data': base64Encode(bytes),
        'saved_at': DateTime.now().toIso8601String(),
      };
    } else {
      if (sourcePath == null || sourcePath.isEmpty) {
        if (bytes != null && bytes.isNotEmpty) {
          entry = await platform.saveBytesToDisk(
            id: id,
            ext: ext,
            bytes: bytes,
            title: title,
            originalName: originalName,
          );
        } else {
          throw Exception('No file selected.');
        }
      } else {
        entry = await platform.copyFileToDisk(
          id: id,
          ext: ext,
          sourcePath: sourcePath,
          title: title,
          originalName: originalName,
        );
      }
    }

    final items = await listFiles();
    items.insert(0, entry);
    await _saveIndex(items);
    return entry;
  }

  static Future<void> deleteFile(String id) async {
    final items = await listFiles();
    final match = items.where((e) => e['id']?.toString() == id).toList();
    if (match.isNotEmpty && !kIsWeb) {
      await platform.deleteFromDisk(match.first);
    }
    items.removeWhere((e) => e['id']?.toString() == id);
    await _saveIndex(items);
  }

  static Future<String> storageDir() async {
    if (kIsWeb) return '';
    final base = await getApplicationDocumentsDirectory();
    return '${base.path}/smartuni_files';
  }
}
