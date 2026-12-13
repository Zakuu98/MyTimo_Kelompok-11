import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

/// Hasil klasifikasi penyakit daun tomat.
class DiseasePrediction {
  /// Label asli dari model, mis. `Tomato___Early_blight`.
  final String rawLabel;

  /// Nama penyakit yang ramah pengguna (Bahasa Indonesia / umum).
  final String displayName;

  /// Tingkat keyakinan dalam persen (0-100).
  final double confidence;

  final bool isHealthy;

  /// 5 prediksi teratas (label tampilan -> persen).
  final List<MapEntry<String, double>> topPredictions;

  const DiseasePrediction({
    required this.rawLabel,
    required this.displayName,
    required this.confidence,
    required this.isHealthy,
    required this.topPredictions,
  });
}

/// Layanan klasifikasi penyakit daun tomat memakai model TFLite
/// (`assets/models/model.tflite`, input 256x256x3 float32).
class DiseaseClassifier {
  DiseaseClassifier._();
  static final DiseaseClassifier instance = DiseaseClassifier._();

  static const String _modelAsset = 'assets/models/model.tflite';
  static const String _labelsAsset = 'assets/models/labels.txt';
  static const int inputSize = 256;

  /// Skala piksel. Model dilatih dengan input yang dibagi 255 (0..1).
  /// Ubah bila saat training memakai preprocessing lain.
  static const double _pixelScale = 1.0 / 255.0;

  Interpreter? _interpreter;
  List<String> _labels = const [];

  static const Map<String, String> _displayNames = {
    'Tomato___Bacterial_spot': 'Bercak Bakteri',
    'Tomato___Early_blight': 'Early Blight',
    'Tomato___Late_blight': 'Late Blight',
    'Tomato___Leaf_Mold': 'Jamur Daun (Leaf Mold)',
    'Tomato___Septoria_leaf_spot': 'Bercak Septoria',
    'Tomato___Spider_mites Two-spotted_spider_mite': 'Tungau Laba-laba',
    'Tomato___Target_Spot': 'Bercak Target',
    'Tomato___Tomato_Yellow_Leaf_Curl_Virus': 'Virus Keriting Kuning',
    'Tomato___Tomato_mosaic_virus': 'Virus Mosaik Tomat',
    'Tomato___healthy': 'Sehat',
  };

  Future<void> _ensureLoaded() async {
    if (_interpreter != null) return;
    _interpreter = await Interpreter.fromAsset(_modelAsset);
    final raw = await rootBundle.loadString(_labelsAsset);
    _labels = raw
        .split('\n')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// Menjalankan inferensi pada berkas gambar [path].
  Future<DiseasePrediction> classifyFile(String path) async {
    await _ensureLoaded();
    final bytes = await File(path).readAsBytes();
    var image = img.decodeImage(bytes);
    if (image == null) {
      throw const FormatException('Gambar tidak dapat dibaca.');
    }
    image = img.bakeOrientation(image);
    final resized = img.copyResize(
      image,
      width: inputSize,
      height: inputSize,
      interpolation: img.Interpolation.average,
    );

    final input = List.generate(
      1,
      (_) => List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final p = resized.getPixel(x, y);
          return [
            p.r.toDouble() * _pixelScale,
            p.g.toDouble() * _pixelScale,
            p.b.toDouble() * _pixelScale,
          ];
        }),
      ),
    );
    final output = [List<double>.filled(_labels.length, 0.0)];
    _interpreter!.run(input, output);

    var probs = output[0];
    // Pastikan berupa probabilitas (softmax) bila model mengeluarkan logit.
    final sum = probs.fold<double>(0, (a, b) => a + b);
    if (probs.any((v) => v < 0) || (sum - 1.0).abs() > 0.01) {
      final maxV = probs.reduce(math.max);
      final exps = probs.map((v) => math.exp(v - maxV)).toList();
      final s = exps.fold<double>(0, (a, b) => a + b);
      probs = exps.map((e) => e / s).toList();
    }

    final order = List<int>.generate(probs.length, (i) => i)
      ..sort((a, b) => probs[b].compareTo(probs[a]));
    final best = order.first;
    final raw = _labels[best];
    return DiseasePrediction(
      rawLabel: raw,
      displayName: _nameOf(raw),
      confidence: probs[best] * 100,
      isHealthy: raw.toLowerCase().contains('healthy'),
      topPredictions: [
        for (final i in order.take(5))
          MapEntry(_nameOf(_labels[i]), probs[i] * 100),
      ],
    );
  }

  String _nameOf(String raw) =>
      _displayNames[raw] ?? raw.replaceAll('Tomato___', '').replaceAll('_', ' ');

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
