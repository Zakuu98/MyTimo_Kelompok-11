import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mytimo/models/disease_catalog.dart';
import 'package:mytimo/services/disease_classifier.dart';

void main() {
  group('DiseaseCatalog lookup', () {
    test('resolves distinct DiseaseModel for each of the 10 classes', () {
      const queries = [
        'Early Blight',
        'Late Blight',
        'Bercak Septoria',
        'Bercak Bakteri',
        'Jamur Daun (Leaf Mold)',
        'Tungau Laba-laba',
        'Bercak Target',
        'Virus Keriting Kuning',
        'Virus Mosaik Tomat',
        'Sehat',
      ];
      final resolvedIds = <String>{};
      final descriptions = <String>{};

      for (final q in queries) {
        final model = DiseaseCatalog.findByNameOrId(q);
        resolvedIds.add(model.id);
        descriptions.add(model.description);
      }

      expect(resolvedIds.length, 10);
      expect(descriptions.length, 10);
    });
  });

  group('Leaf validation', () {
    test('rejects flat/non-leaf image and accepts textured leaf-green image',
        () async {
      final tmpDir = await Directory.systemTemp.createTemp('mytimo_leaf_test_');
      try {
        // 1. Gambar polos cokelat (meja/dinding) -> harus ditolak
        final desk = img.Image(width: 64, height: 64);
        img.fill(desk, color: img.ColorRgb8(135, 95, 70));
        final deskPath = '${tmpDir.path}/desk.png';
        await File(deskPath).writeAsBytes(img.encodePng(desk));

        final deskResult = await DiseaseClassifier.instance.validateFile(deskPath);
        expect(deskResult.isValid, isFalse);

        // 2. Gambar bertekstur daun hijau di tengah -> harus diterima
        final leaf = img.Image(width: 64, height: 64);
        img.fill(leaf, color: img.ColorRgb8(180, 170, 165));
        for (var y = 14; y < 50; y++) {
          for (var x = 14; x < 50; x++) {
            final shade = ((x + y) % 3) * 18;
            leaf.setPixelRgb(x, y, 45 + shade, 125 + shade, 40);
          }
        }
        final leafPath = '${tmpDir.path}/leaf.png';
        await File(leafPath).writeAsBytes(img.encodePng(leaf));

        final leafResult = await DiseaseClassifier.instance.validateFile(leafPath);
        expect(leafResult.isValid, isTrue);
      } finally {
        await tmpDir.delete(recursive: true);
      }
    });
  });
}
