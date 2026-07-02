import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/app_colors.dart';
import '../../services/local_file_service.dart';

class UploadFileScreen extends StatefulWidget {
  const UploadFileScreen({super.key});

  @override
  State<UploadFileScreen> createState() => _UploadFileScreenState();
}

class _UploadFileScreenState extends State<UploadFileScreen> {
  final _titleController = TextEditingController();
  final _imagePicker = ImagePicker();
  PlatformFile? _picked;
  Uint8List? _pickedBytes;
  String _pickedName = '';
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
        allowMultiple: false,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        setState(() {
          _picked = file;
          _pickedBytes = file.bytes;
          _pickedName = file.name;
        });
        return;
      }
    } catch (e) {
      if (mounted) _show('File picker: $e');
    }

    await _pickImageFallback();
  }

  Future<void> _pickImageFallback() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _picked = null;
        _pickedBytes = bytes;
        _pickedName = image.name;
      });
    } catch (e) {
      if (mounted) _show('Could not open gallery: $e');
    }
  }

  Future<void> _save() async {
    final hasFile = _pickedBytes != null && _pickedBytes!.isNotEmpty;
    final hasPath = _picked?.path != null && _picked!.path!.isNotEmpty;

    if (!hasFile && !hasPath) {
      _show('Please select a file or image first.');
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      _show('Please enter a title.');
      return;
    }

    setState(() => _saving = true);
    try {
      await LocalFileService.saveFile(
        sourcePath: hasPath ? _picked!.path : null,
        bytes: _pickedBytes ?? _picked?.bytes,
        title: _titleController.text.trim(),
        originalName: _pickedName.isNotEmpty
            ? _pickedName
            : (_picked?.name ?? 'file'),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('File saved on this device')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      _show(e.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _show(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayName = _pickedName.isNotEmpty
        ? _pickedName
        : (_picked?.name ?? 'Choose file or image');

    return Scaffold(
      appBar: AppBar(title: const Text('Upload File')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.error.withValues(alpha: 0.3),
              ),
            ),
            child: Text(
              'Only save important files here (PDF or images). Files are stored locally on your phone.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'File title'),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.attach_file),
            label: Text(displayName, overflow: TextOverflow.ellipsis),
          ),
          if (!kIsWeb) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _pickImageFallback,
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Pick from gallery'),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Save to device'),
            ),
          ),
        ],
      ),
    );
  }
}
