import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Decodes a `data:image/...;base64,...` URI into bytes if applicable.
Uint8List? tryDecodeDataUri(String? url) {
  if (url == null || !url.startsWith('data:image/')) return null;
  final comma = url.indexOf(',');
  if (comma < 0) return null;
  try {
    return base64Decode(url.substring(comma + 1));
  } catch (_) {
    return null;
  }
}

/// Renders either a network URL, a base64 data URI (Demo / offline mode),
/// or a clean fallback widget (e.g. initials).
class AppPhotoView extends StatelessWidget {
  final String? photoUrl;
  final double width;
  final double height;
  final BoxFit fit;
  final Widget fallback;

  const AppPhotoView({
    super.key,
    required this.photoUrl,
    required this.width,
    required this.height,
    this.fit = BoxFit.cover,
    required this.fallback,
  });

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    if (url == null || url.isEmpty) return fallback;

    final dataBytes = tryDecodeDataUri(url);
    if (dataBytes != null) {
      return Image.memory(
        dataBytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => fallback,
      );
    }

    return Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => fallback,
    );
  }
}
