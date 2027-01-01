import 'dart:io';

import 'package:flutter/material.dart';

import '../app_state.dart';

/// Notlara eklenen görseli tam ekranda, yakınlaştırılabilir gösterir.
class NoteImageViewer extends StatelessWidget {
  final String imageName;
  final String title;

  const NoteImageViewer({
    super.key,
    required this.imageName,
    this.title = 'Not görseli',
  });

  static Future<void> open(
    BuildContext context, {
    required String imageName,
    String title = 'Not görseli',
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => NoteImageViewer(imageName: imageName, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final file = store.imageFile(imageName);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title),
      ),
      body: Center(
        child: file.existsSync()
            ? InteractiveViewer(
                minScale: 0.5,
                maxScale: 6,
                child: Image.file(
                  file,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 64,
                  ),
                ),
              )
            : const Icon(
                Icons.image_not_supported_outlined,
                color: Colors.white,
                size: 64,
              ),
      ),
    );
  }
}
