import 'dart:convert';

import 'package:flutter/material.dart';

/// Renders a space image from either a network URL or a base64 data URI.
class SpaceImage extends StatelessWidget {
  const SpaceImage({
    super.key,
    required this.source,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.fallbackIconSize = 32,
  });

  final String source;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double fallbackIconSize;

  @override
  Widget build(BuildContext context) {
    if (source.startsWith('data:image/')) {
      final commaIndex = source.indexOf(',');
      if (commaIndex != -1) {
        try {
          final bytes = base64Decode(source.substring(commaIndex + 1));
          return Image.memory(
            bytes,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => _fallback(),
          );
        } catch (_) {
          return _fallback();
        }
      }
    }

    if (source.isNotEmpty) {
      return Image.network(
        source,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, __, ___) => _fallback(),
      );
    }

    return _fallback();
  }

  Widget _fallback() => Container(
        width: width,
        height: height,
        color: Colors.blueGrey.shade100,
        alignment: Alignment.center,
        child: Icon(
          Icons.home_work,
          size: fallbackIconSize,
          color: const Color(0xFF12345A),
        ),
      );
}
