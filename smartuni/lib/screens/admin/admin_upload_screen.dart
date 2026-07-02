import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../constants/app_colors.dart';
import '../../constants/app_text_styles.dart';

class AdminUploadScreen extends StatefulWidget {
  const AdminUploadScreen({super.key});

  @override
  State<AdminUploadScreen> createState() => _AdminUploadScreenState();
}

class _AdminUploadScreenState extends State<AdminUploadScreen> {
  final ImagePicker _picker = ImagePicker();
  File? _selectedFile;
  bool _uploading = false;
  String _title = '';
  String _description = '';
  final List<Map<String, String>> _uploads = [];

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return;
    setState(() => _selectedFile = File(picked.path));
  }

  Future<void> _uploadFile() async {
    if (_selectedFile == null || _title.isEmpty || _description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an image and enter title + description.')),
      );
      return;
    }

    setState(() => _uploading = true);
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted) return;

    setState(() {
      _uploading = false;
      _uploads.insert(0, {
        'title': _title,
        'description': _description,
        'fileName': _selectedFile!.path.split('/').last,
        'date': DateTime.now().toString().split(' ').first,
      });
      _selectedFile = null;
      _title = '';
      _description = '';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Upload completed successfully.')),
    );
  }

  Widget _buildUploadPreview() {
    return Container(
      height: 240,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: _selectedFile == null
          ? Center(
              child: Text('No image selected yet.', style: AppTextStyles.body.copyWith(color: AppColors.textSecondary)),
            )
          : ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.file(_selectedFile!, fit: BoxFit.cover),
            ),
    );
  }

  Widget _buildUploadItem(Map<String, String> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item['title'] ?? '', style: AppTextStyles.subheading),
          const SizedBox(height: 6),
          Text(item['description'] ?? '', style: AppTextStyles.body),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(item['fileName'] ?? '', style: AppTextStyles.caption),
              const Spacer(),
              Text(item['date'] ?? '', style: AppTextStyles.caption),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: const Text('Upload resources'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Upload content', style: AppTextStyles.heading),
              const SizedBox(height: 10),
              Text('Select an image, add title and description, then upload to save it for admin resources.', style: AppTextStyles.body),
              const SizedBox(height: 24),
              _buildUploadPreview(),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Gallery'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Camera'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                onChanged: (value) => _title = value,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(20)), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                onChanged: (value) => _description = value,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(20)), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _uploading ? null : _uploadFile,
                  child: _uploading
                      ? const CircularProgressIndicator(color: AppColors.onPrimary)
                      : const Text('Upload now'),
                ),
              ),
              const SizedBox(height: 28),
              Text('Previous uploads', style: AppTextStyles.subheading),
              const SizedBox(height: 16),
              if (_uploads.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text('No uploads yet. Complete an upload to see it here.', style: AppTextStyles.body),
                )
              else
                Column(
                  children: _uploads.map(_buildUploadItem).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
