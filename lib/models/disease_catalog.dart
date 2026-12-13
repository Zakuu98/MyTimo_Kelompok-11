import '../models/disease_model.dart';

/// Katalog lengkap 10 kelas daun tomat (sesuai label model TFLite) untuk
/// referensi deskripsi, langkah penanganan, dan pencegahan.
class DiseaseCatalog {
  DiseaseCatalog._();

  static const List<DiseaseModel> allDiseases = [
    DiseaseModel(
      id: 'early_blight',
      localName: 'Early Blight',
      scientificName: 'Alternaria solani',
      category: 'Jamur',
      description:
          'Bercak cincin konsentris cokelat kehitaman pada daun bagian bawah tanaman tomat. Menyebabkan daun menguning, mengering, dan gugur sebelum panen.',
      treatmentSteps: [
        'Pangkas daun bawah yang terinfeksi dan buang jauh dari area kebun.',
        'Semprotkan fungisida kontak berbahan aktif Mankozeb atau tembaga sesuai dosis.',
        'Atur jarak tanam agar sirkulasi udara di sekitar kanopi lebih lancar.',
      ],
      preventionSteps: [
        'Lakukan rotasi tanaman non-Solanaceae minimal 2 musim.',
        'Gunakan mulsa plastik perak untuk menekan percikan spora dari tanah.',
        'Hindari penyiraman daun secara langsung dari atas tajuk.',
      ],
      imagePath: 'assets/images/hero_tomatoes.webp',
    ),
    DiseaseModel(
      id: 'dis_01',
      localName: 'Late Blight',
      scientificName: 'Phytophthora infestans',
      category: 'Jamur Air',
      description:
          'Penyakit hawar daun dan busuk buah yang menyebar sangat cepat saat cuaca lembap dan sejuk. Ditandai bercak basah kehijauan hingga cokelat gelap pada daun.',
      treatmentSteps: [
        'Segera pangkas atau cabut tanaman yang terserang parah agar tidak menular.',
        'Aplikasikan fungisida berbahan klorotalonil atau mankozeb secara berkala.',
        'Kurangi kepadatan kanopi dan perbaiki drainase lahan.',
      ],
      preventionSteps: [
        'Gunakan bibit sehat dan varietas yang lebih tahan hawar daun.',
        'Hindari penyiraman overhead terutama pada sore atau malam hari.',
        'Pantau rutin kondisi daun saat kelembapan udara tinggi atau berkabut.',
      ],
      imagePath: 'assets/images/disease_late_blight.webp',
    ),
    DiseaseModel(
      id: 'dis_02',
      localName: 'Bercak Septoria',
      scientificName: 'Septoria lycopersici',
      category: 'Jamur',
      description:
          'Bercak daun kecil berbentuk bulat dengan pusat kelabu keputihan dan tepi cokelat tua. Umumnya menyerang daun bagian bawah terlebih dahulu.',
      treatmentSteps: [
        'Petik dan musnahkan daun tua yang memiliki bercak septoria.',
        'Semprot fungisida tembaga atau klorotalonil pada bagian bawah daun.',
        'Jangan menyentuh atau merawat tanaman saat kondisi daun masih basah.',
      ],
      preventionSteps: [
        'Pasang mulsa untuk mencegah percikan air tanah ke daun bawah.',
        'Jaga jarak tanam minimal 50-60 cm dan lakukan rotasi tanaman.',
        'Bersihkan gulma serta sisa tanaman setelah masa panen.',
      ],
      imagePath: 'assets/images/disease_septoria.webp',
    ),
    DiseaseModel(
      id: 'bacterial_spot',
      localName: 'Bercak Bakteri',
      scientificName: 'Xanthomonas campestris pv. vesicatoria',
      category: 'Bakteri',
      description:
          'Bercak kecil berair berwarna cokelat kehitaman pada daun dan buah yang dapat menyebabkan daun berlubang, menguning, dan rontok.',
      treatmentSteps: [
        'Buang dan musnahkan daun serta buah yang menunjukkan bercak bakteri.',
        'Semprot bakterisida berbahan tembaga sesuai dosis anjuran.',
        'Hentikan penyiraman dari atas tajuk dan siram hanya di pangkal batang.',
      ],
      preventionSteps: [
        'Gunakan benih dan bibit bebas penyakit bersertifikat.',
        'Sterilkan alat pangkas sebelum berpindah ke tanaman lain.',
        'Lakukan rotasi tanaman dengan komoditas selain famili terung-terungan.',
      ],
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    DiseaseModel(
      id: 'leaf_mold',
      localName: 'Jamur Daun (Leaf Mold)',
      scientificName: 'Passalora fulva',
      category: 'Jamur',
      description:
          'Bercak kuning pucat pada permukaan atas daun disertai lapisan spora keunguan atau zaitun di sisi bawah daun, sering muncul di rumah kaca yang lembap.',
      treatmentSteps: [
        'Pangkas daun bawah yang terinfeksi dan jauhkan dari area tanam.',
        'Turunkan kelembapan dengan membuka ventilasi dan mengatur jarak tanam.',
        'Aplikasikan fungisida yang direkomendasikan bila serangan mulai meluas.',
      ],
      preventionSteps: [
        'Jaga kelembapan greenhouse di bawah 85% dengan sirkulasi udara baik.',
        'Siram tanaman di pagi hari agar permukaan daun cepat mengering.',
        'Bersihkan sisa daun gugur secara berkala.',
      ],
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    DiseaseModel(
      id: 'spider_mites',
      localName: 'Tungau Laba-laba',
      scientificName: 'Tetranychus urticae',
      category: 'Hama',
      description:
          'Serangan hama tungau berukuran sangat kecil di balik daun yang menyebabkan bintik-bintik kuning halus, daun kusam keperakan, serta jaring halus.',
      treatmentSteps: [
        'Semprot bagian bawah daun dengan air bertekanan sedang untuk menekan tungau.',
        'Gunakan akarisida, sabun insektisida, atau minyak nimba sesuai dosis.',
        'Buang daun yang sudah rusak berat agar koloni tidak menyebar.',
      ],
      preventionSteps: [
        'Jaga kelembapan lahan karena tungau berkembang cepat saat panas dan kering.',
        'Periksa bagian bawah daun secara rutin terutama di musim kemarau.',
        'Kendalikan gulma inang di sekitar bedengan tomat.',
      ],
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    DiseaseModel(
      id: 'target_spot',
      localName: 'Bercak Target',
      scientificName: 'Corynespora cassiicola',
      category: 'Jamur',
      description:
          'Bercak cokelat berbentuk cincin konsentris menyerupai papan target yang dapat melebar pada daun, batang, hingga buah tomat.',
      treatmentSteps: [
        'Petik dan buang daun yang bergejala bercak target dari area kebun.',
        'Semprot fungisida protektif atau sistemik sesuai aturan pakai.',
        'Pangkas daun berlebih agar cahaya matahari masuk dan tajuk tidak lembap.',
      ],
      preventionSteps: [
        'Hindari penyiraman yang membasahi daun terutama menjelang malam.',
        'Jaga sanitasi kebun dan buang sisa tanaman terinfeksi.',
        'Atur jarak tanam ideal agar sirkulasi udara tetap optimal.',
      ],
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    DiseaseModel(
      id: 'yellow_leaf_curl',
      localName: 'Virus Keriting Kuning',
      scientificName: 'Tomato Yellow Leaf Curl Virus (TYLCV)',
      category: 'Virus',
      description:
          'Infeksi virus yang ditularkan kutu kebul (Bemisia tabaci). Daun muda menguning di tepi, menggulung ke atas, berukuran kecil, dan tanaman menjadi kerdil.',
      treatmentSteps: [
        'Cabut dan musnahkan tanaman terinfeksi agar tidak menjadi sumber penularan.',
        'Kendalikan populasi kutu kebul dengan perangkap kuning dan insektisida.',
        'Bersihkan gulma sekitar lahan yang berpotensi menjadi inang kutu kebul.',
      ],
      preventionSteps: [
        'Gunakan mulsa plastik perak dan jaring serangga di persemaian.',
        'Tanam varietas tomat yang toleran atau tahan terhadap TYLCV.',
        'Pantau keberadaan kutu kebul sejak fase bibit.',
      ],
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    DiseaseModel(
      id: 'mosaic_virus',
      localName: 'Virus Mosaik Tomat',
      scientificName: 'Tomato Mosaic Virus (ToMV)',
      category: 'Virus',
      description:
          'Menyebabkan pola belang hijau muda dan hijau tua seperti mosaik pada daun, disertai daun mengeriting, menyempit, dan pertumbuhan terhambat.',
      treatmentSteps: [
        'Cabut dan musnahkan tanaman yang terinfeksi virus karena belum ada obatnya.',
        'Cuci tangan dengan sabun dan sterilkan alat kebun sebelum menyentuh tanaman sehat.',
        'Pisahkan area kerja antara blok sehat dan blok terdampak.',
      ],
      preventionSteps: [
        'Gunakan benih bersertifikat bebas virus dan varietas tahan ToMV.',
        'Hindari merokok atau memegang produk tembakau sebelum merawat tomat.',
        'Desinfeksi gunting pangkas dan ajir secara rutin.',
      ],
      imagePath: 'assets/custom_assets/images/jamur_septoria.png',
    ),
    DiseaseModel(
      id: 'healthy',
      localName: 'Sehat',
      scientificName: 'Solanum lycopersicum (Normal)',
      category: 'Sehat',
      description:
          'Daun tomat tampak hijau segar merata tanpa bercak jamur, bakteri, hama tungau, ataupun gejala keriting virus.',
      treatmentSteps: [
        'Lanjutkan penyiraman teratur di pangkal batang pada pagi hari.',
        'Berikan pemupukan berimbang sesuai fase pertumbuhan tanaman.',
        'Lakukan pemantauan visual berkala untuk deteksi dini gangguan.',
      ],
      preventionSteps: [
        'Pertahankan kebersihan bedengan dan sirkulasi udara antar tanaman.',
        'Gunakan mulsa dan hindari membasahi daun secara berlebihan.',
        'Pindai daun secara rutin setiap minggu dengan MyTimo.',
      ],
      imagePath: 'assets/images/hero_tomatoes.webp',
    ),
  ];

  /// Mencari [DiseaseModel] berdasarkan id, nama lokal, atau label mentah model.
  static DiseaseModel findByNameOrId(
    String query, {
    List<DiseaseModel>? extraSources,
  }) {
    final norm = _normalize(query);
    final combined = <DiseaseModel>[
      ...?extraSources,
      ...allDiseases,
    ];

    for (final d in combined) {
      if (_normalize(d.id) == norm || _normalize(d.localName) == norm) {
        return d;
      }
    }

    // Alias pencocokan nama kelas / variasi penamaan
    const aliasMap = {
      'septoria': 'dis_02',
      'bercak septoria': 'dis_02',
      'septoria leaf spot': 'dis_02',
      'late blight': 'dis_01',
      'early blight': 'early_blight',
      'bacterial spot': 'bacterial_spot',
      'bercak bakteri': 'bacterial_spot',
      'leaf mold': 'leaf_mold',
      'jamur daun': 'leaf_mold',
      'spider mites': 'spider_mites',
      'tungau': 'spider_mites',
      'target spot': 'target_spot',
      'bercak target': 'target_spot',
      'yellow leaf curl': 'yellow_leaf_curl',
      'keriting kuning': 'yellow_leaf_curl',
      'mosaic virus': 'mosaic_virus',
      'mosaik': 'mosaic_virus',
      'daun sehat': 'healthy',
      'sehat': 'healthy',
      'healthy': 'healthy',
    };

    for (final entry in aliasMap.entries) {
      if (norm.contains(entry.key)) {
        for (final d in combined) {
          if (d.id == entry.value) return d;
        }
      }
    }

    for (final d in combined) {
      final ln = _normalize(d.localName);
      final sn = _normalize(d.scientificName);
      if (norm.isNotEmpty && (ln.contains(norm) || norm.contains(ln) || sn.contains(norm))) {
        return d;
      }
    }

    return allDiseases.first;
  }

  static String _normalize(String s) =>
      s.toLowerCase().replaceAll('tomato___', '').replaceAll('_', ' ').trim();
}
