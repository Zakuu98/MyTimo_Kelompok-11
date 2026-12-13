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

  /// Rekomendasi penanganan sesuai penyakit.
  final List<String> recommendations;

  const DiseasePrediction({
    required this.recommendations,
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

  static const List<String> _defaultRecommendation = [
    'Pantau perkembangan gejala pada daun secara berkala.',
    'Konsultasikan dengan penyuluh pertanian setempat.',
  ];

  static const Map<String, List<String>> _recommendations = {
    'Tomato___Bacterial_spot': [
      'Buang dan musnahkan daun serta buah yang bergejala.',
      'Hindari menyiram dari atas tajuk; gunakan penyiraman di pangkal tanaman.',
      'Semprot bakterisida berbahan tembaga sesuai dosis anjuran.',
      'Gunakan benih sehat dan lakukan rotasi tanaman.',
    ],
    'Tomato___Early_blight': [
      'Pangkas dan buang daun bawah yang bergejala.',
      'Kurangi kelembapan dan hindari menyiram dari atas tajuk.',
      'Berikan fungisida tembaga atau mankozeb secara berkala.',
      'Beri mulsa agar percikan tanah tidak menempel pada daun.',
    ],
    'Tomato___Late_blight': [
      'Segera cabut dan musnahkan tanaman yang parah agar tidak menular.',
      'Semprot fungisida (mis. berbahan klorotalonil atau mankozeb) segera.',
      'Perbaiki drainase dan jaga jarak tanam agar sirkulasi udara baik.',
      'Waspadai cuaca lembap dan dingin; periksa tanaman lebih sering.',
    ],
    'Tomato___Leaf_Mold': [
      'Turunkan kelembapan; perbaiki ventilasi dan jarak tanam.',
      'Pangkas daun bawah yang bergejala dan buang dari lahan.',
      'Gunakan fungisida sesuai anjuran bila serangan meluas.',
      'Hindari membasahi daun saat menyiram.',
    ],
    'Tomato___Septoria_leaf_spot': [
      'Buang daun bergejala, terutama daun bagian bawah.',
      'Berikan fungisida tembaga atau klorotalonil secara berkala.',
      'Hindari menyiram dari atas dan jangan menyentuh tanaman saat basah.',
      'Lakukan rotasi tanaman dan bersihkan sisa tanaman setelah panen.',
    ],
    'Tomato___Spider_mites Two-spotted_spider_mite': [
      'Semprot air bertekanan pada bagian bawah daun untuk menurunkan populasi tungau.',
      'Gunakan akarisida atau sabun insektisida/minyak nimba sesuai anjuran.',
      'Jaga kelembapan; tungau berkembang pesat saat panas dan kering.',
      'Buang daun yang sangat terserang.',
    ],
    'Tomato___Target_Spot': [
      'Buang daun bergejala dan jaga kebersihan lahan.',
      'Perbaiki sirkulasi udara dengan mengatur jarak tanam dan pemangkasan.',
      'Semprot fungisida yang sesuai secara berkala.',
      'Hindari penyiraman yang membasahi daun.',
    ],
    'Tomato___Tomato_Yellow_Leaf_Curl_Virus': [
      'Cabut dan musnahkan tanaman terinfeksi; virus tidak dapat diobati.',
      'Kendalikan kutu kebul (vektor) dengan perangkap kuning dan insektisida.',
      'Gunakan mulsa perak dan jaring pelindung pada persemaian.',
      'Tanam varietas yang tahan virus keriting kuning.',
    ],
    'Tomato___Tomato_mosaic_virus': [
      'Cabut dan musnahkan tanaman terinfeksi; tidak ada obatnya.',
      'Cuci tangan dan sterilkan alat sebelum menyentuh tanaman sehat.',
      'Jangan merokok di dekat tanaman (virus dapat terbawa dari tembakau).',
      'Gunakan benih bersertifikat dan varietas tahan.',
    ],
    'Tomato___healthy': [
      'Tanaman terlihat sehat. Lanjutkan perawatan rutin.',
      'Siram secara teratur di pangkal tanaman dan beri pupuk berimbang.',
      'Lakukan pemindaian berkala untuk deteksi dini.',
    ],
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
      recommendations: _recommendations[raw] ?? _defaultRecommendation,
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
