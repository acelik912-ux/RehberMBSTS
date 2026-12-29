import 'dart:convert';

import 'package:archive/archive.dart';

import 'store.dart';

/// A fully decoded and schema-checked Rehber MBSTS archive.
/// Decoding is deliberately side-effect free: no user file is written here.
class RehberBackupArchive {
  const RehberBackupArchive({required this.data, required this.images});

  final Map<String, dynamic> data;
  final Map<String, List<int>> images;
}

RehberBackupArchive decodeRehberBackup(List<int> bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  Map<String, dynamic>? data;
  final images = <String, List<int>>{};

  for (final file in archive.files) {
    if (!file.isFile) continue;
    if (file.name == 'rehber_veri.json') {
      if (data != null) {
        throw const FormatException('Yedekte birden fazla rehber_veri.json var.');
      }
      final decoded = jsonDecode(utf8.decode(file.content as List<int>));
      if (decoded is! Map) {
        throw const FormatException('Yedek veri dosyası JSON nesnesi değil.');
      }
      data = Map<String, dynamic>.from(decoded);
      continue;
    }

    if (file.name.startsWith('gorseller/')) {
      final name = file.name.substring('gorseller/'.length);
      // Exporter writes only basenames. Reject paths, traversal and empty names.
      if (name.isEmpty ||
          name == '.' ||
          name == '..' ||
          name.contains('/') ||
          name.contains('\\') ||
          name.contains('\u0000')) {
        throw const FormatException('Yedekte geçersiz görsel dosya adı var.');
      }
      if (images.containsKey(name)) {
        throw FormatException('Yedekte aynı görsel birden fazla kez var: $name');
      }
      images[name] = List<int>.from(file.content as List<int>);
    }
  }

  if (data == null) {
    throw const FormatException('Bu dosya bir Rehber MBSTS yedeği değil.');
  }

  // Validate the entire data schema in an isolated Store before touching live data.
  Store.validateBackupData(data);
  return RehberBackupArchive(data: data, images: images);
}
