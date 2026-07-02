import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Decodes a base64 image string (raw or data-URI) into bytes.
Uint8List? decodeBase64Image(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  try {
    var data = raw.trim();
    if (data.contains(',')) {
      data = data.split(',').last;
    }
    return base64Decode(data);
  } catch (_) {
    return null;
  }
}

Widget buildBase64Image(
  String? raw, {
  BoxFit fit = BoxFit.cover,
  double? width,
  double? height,
  Widget? placeholder,
}) {
  final bytes = decodeBase64Image(raw);
  if (bytes == null) {
    return placeholder ?? const SizedBox.shrink();
  }
  return Image.memory(
    bytes,
    width: width,
    height: height,
    fit: fit,
    errorBuilder: (_, __, ___) =>
        placeholder ?? const Icon(Icons.broken_image_outlined),
  );
}

Widget messageCoverPlaceholder({double? height}) {
  return Container(
    height: height,
    width: double.infinity,
    color: const Color(0xFFE4E8ED),
    child: const Center(
      child: Icon(
        Icons.image_outlined,
        size: 56,
        color: Color(0xFF9AA8B8),
      ),
    ),
  );
}
