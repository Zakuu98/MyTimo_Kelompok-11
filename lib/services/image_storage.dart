import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class ImageStorage {
  ImageStorage._();

  static Future<String> persistScanImage(String sourcePath) async {
    if (kIsWeb || sourcePath.isEmpty || sourcePath.startsWith('assets/')) {
      return sourcePath;
    }
    try {
      final srcFile = File(sourcePath);
      if (!await srcFile.exists()) return sourcePath;

      final dbDir = await getDatabasesPath();
      final targetDir = Directory(p.join(p.dirname(dbDir), 'scan_images'));
      if (!await targetDir.exists()) {
        await targetDir.create(recursive: true);
      }

      if (p.isWithin(targetDir.path, sourcePath)) {
        return sourcePath;
      }

      final ext = p.extension(sourcePath).isNotEmpty
          ? p.extension(sourcePath)
          : '.jpg';
      final fileName = 'scan_${DateTime.now().millisecondsSinceEpoch}$ext';
      final destPath = p.join(targetDir.path, fileName);
      final copied = await srcFile.copy(destPath);
      return copied.path;
    } catch (_) {
      return sourcePath;
    }
  }
}
