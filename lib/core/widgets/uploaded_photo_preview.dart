import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Returns true only when [raw] represents a real URL/file path, ignoring defaults like '🛵'.
bool isUploadedImagePath(String? raw) {
  final trimmed = (raw ?? '').trim();
  if (trimmed.isEmpty) return false;
  final lower = trimmed.toLowerCase();
  return lower.startsWith('http://') ||
      lower.startsWith('https://') ||
      trimmed.contains('/') ||
      trimmed.contains('\\') ||
      RegExp(r'\.[a-z0-9]{2,5}$', caseSensitive: false).hasMatch(trimmed);
}

/// Extracts a clean human-readable filename from a Cloudinary URL or path.
String formatUploadedFileName(
  String rawPathOrUrl, {
  String fallbackLabel = 'Photo Uploaded',
}) {
  final trimmed = rawPathOrUrl.trim();
  if (trimmed.isEmpty) return '';

  String name = trimmed;
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      name = Uri.decodeComponent(uri.pathSegments.last);
    } else {
      return fallbackLabel;
    }
  } else {
    final segments = trimmed.split(RegExp(r'[/\\]'));
    name = segments.isNotEmpty ? segments.last : trimmed;
  }

  // Strip backend multer timestamp prefix e.g. "1796802623527-filename.png"
  name = name.replaceFirst(RegExp(r'^\d{10,}-'), '').trim();
  return name.isEmpty ? fallbackLabel : name;
}

/// Renders an uploaded image preview from local picked [bytes] or network [imagePath],
/// falling back gracefully to [fallback] for offline/placeholder filenames.
class UploadedPhotoThumbnail extends StatelessWidget {
  const UploadedPhotoThumbnail({
    super.key,
    required this.fallback,
    this.bytes,
    this.imagePath = '',
    this.width = 48,
    this.height = 48,
    this.isCircular = false,
    this.borderRadius = 10,
    this.isUploading = false,
  });

  final Uint8List? bytes;
  final String imagePath;
  final double width;
  final double height;
  final bool isCircular;
  final double borderRadius;
  final Widget fallback;
  final bool isUploading;

  bool get _hasNetworkUrl {
    final normalized = imagePath.trim().toLowerCase();
    return normalized.startsWith('http://') ||
        normalized.startsWith('https://');
  }

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (bytes != null && bytes!.isNotEmpty) {
      content = Image.memory(
        bytes!,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    } else if (_hasNetworkUrl) {
      content = Image.network(
        imagePath.trim(),
        width: width,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Stack(
            alignment: Alignment.center,
            children: [
              fallback,
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ],
          );
        },
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      content = fallback;
    }

    if (isUploading) {
      content = Stack(
        alignment: Alignment.center,
        children: [
          content,
          Container(
            width: width,
            height: height,
            color: Colors.black.withValues(alpha: 0.35),
            alignment: Alignment.center,
            child: const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                color: Colors.white,
              ),
            ),
          ),
        ],
      );
    }

    if (isCircular) {
      return ClipOval(
        child: SizedBox(
          width: width,
          height: height,
          child: content,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: content,
      ),
    );
  }
}
