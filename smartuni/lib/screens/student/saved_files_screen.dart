import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/local_file_service.dart';
import '../../utils/app_theme_extensions.dart';

class SavedFilesScreen extends StatefulWidget {
  const SavedFilesScreen({super.key});

  @override
  State<SavedFilesScreen> createState() => _SavedFilesScreenState();
}

class _SavedFilesScreenState extends State<SavedFilesScreen> {
  List<Map<String, dynamic>> _files = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final files = await LocalFileService.listFiles();
    if (mounted) {
      setState(() {
        _files = files;
        _loading = false;
      });
    }
  }

  Uint8List? _fileBytes(Map<String, dynamic> file) {
    final webData = file['web_data']?.toString();
    if (webData == null || webData.isEmpty) return null;
    return base64Decode(webData);
  }

  Future<void> _openFile(Map<String, dynamic> file) async {
    if (kIsWeb) {
      await _shareFile(file);
      return;
    }
    final path = file['path']?.toString() ?? '';
    if (path.isEmpty) return;
    await OpenFilex.open(path);
  }

  Future<void> _shareFile(Map<String, dynamic> file) async {
    final name = file['original_name']?.toString() ?? 'file';
    if (kIsWeb) {
      final bytes = _fileBytes(file);
      if (bytes == null) return;
      await Share.shareXFiles(
        [XFile.fromData(bytes, name: name, mimeType: _mimeFor(name))],
        text: file['title']?.toString(),
      );
      return;
    }
    final path = file['path']?.toString() ?? '';
    if (path.isEmpty) return;
    await Share.shareXFiles([XFile(path)], text: file['title']?.toString());
  }

  String _mimeFor(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'application/octet-stream';
  }

  Future<void> _deleteFile(Map<String, dynamic> file) async {
    await LocalFileService.deleteFile(file['id']?.toString() ?? '');
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved Files')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _files.isEmpty
              ? Center(
                  child: Text(
                    'No saved files yet.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: context.secondaryText,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _files.length,
                  itemBuilder: (context, index) {
                    final file = _files[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.insert_drive_file),
                        title: Text(file['title']?.toString() ?? 'Untitled'),
                        subtitle: Text(
                          file['original_name']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'open') _openFile(file);
                            if (value == 'share') _shareFile(file);
                            if (value == 'delete') _deleteFile(file);
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'open', child: Text('Open')),
                            PopupMenuItem(
                              value: 'share',
                              child: Text('Download / Share'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                        onTap: () => _openFile(file),
                      ),
                    );
                  },
                ),
    );
  }
}
