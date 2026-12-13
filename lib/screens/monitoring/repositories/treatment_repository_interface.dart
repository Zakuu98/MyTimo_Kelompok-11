abstract class TreatmentRepositoryInterface {
  Future<String?> getActiveTreatmentSummary(String plantId);

  Future<String?> getTreatmentSummaryForScan(String scanId);
}

class MockTreatmentRepository implements TreatmentRepositoryInterface {
  final Map<String, String?> sampleTreatments;
  final Map<String, String?> sampleScanTreatments;
  final Duration delay;

  const MockTreatmentRepository({
    this.delay = const Duration(milliseconds: 100),
    this.sampleTreatments = const {
      'plant_cherry_a': 'Pemupukan NPK Seimbang & Pemangkasan Daun Bawah',
      'plant_servo_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)',
      'plant_beef_b': 'Semprot Bakterisida Tembaga Oksiklorida 2g/L (Hari ke-2)',
      'plant_mawar_c': null,
      'plant_roma_c': null,
      'plant_roma_b': 'Semprot Fungisida Mankozeb 2g/L setiap 7 hari',
    },
    this.sampleScanTreatments = const {
      'scan_003': 'Treatment: Pemangkasan & Pemupukan NPK',
      'scan_001': 'Treatment: Semprot Fungisida Mankozeb 2g/L',
      'scan_004': 'Treatment: Semprot Bakterisida Tembaga Oksiklorida 2g/L',
      'scan_roma_003': 'Treatment: Semprot Mankozeb 2g/L setiap 7 hari (Hari ke-2)',
      'scan_roma_002': 'Treatment: Isolasi tanaman & Semprot Mankozeb perdana',
      'scan_roma_001': null,
    },
  });

  @override
  Future<String?> getActiveTreatmentSummary(String plantId) async {
    if (delay > Duration.zero) await Future.delayed(delay);

    if (sampleTreatments.containsKey(plantId)) {
      return sampleTreatments[plantId];
    }

    return null;
  }

  @override
  Future<String?> getTreatmentSummaryForScan(String scanId) async {
    if (delay > Duration.zero) {
      await Future.delayed(
        delay == const Duration(milliseconds: 100)
            ? const Duration(milliseconds: 50)
            : delay,
      );
    }

    if (sampleScanTreatments.containsKey(scanId)) {
      return sampleScanTreatments[scanId];
    }

    return null;
  }
}
