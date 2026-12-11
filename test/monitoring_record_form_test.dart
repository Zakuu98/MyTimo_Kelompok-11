import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/comparison_screen.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/monitoring_record_models.dart';
import 'package:mytimo/screens/monitoring/monitoring_record_form_screen.dart';
import 'package:mytimo/screens/monitoring/recap_screen.dart';
import 'package:mytimo/screens/monitoring/record_detail_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/monitoring_record_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_date_helper.dart';
import 'helpers/phone_surface.dart';

class _FailingSaveRecordRepo extends InMemoryMonitoringRecordRepository {
  _FailingSaveRecordRepo({super.initialRecords})
      : super(delay: Duration.zero);

  @override
  Future<MonitoringRecord> createRecord(MonitoringRecord record) async {
    throw Exception('gagal simpan');
  }

  @override
  Future<MonitoringRecord> updateRecord(MonitoringRecord record) async {
    throw Exception('gagal perbarui');
  }
}

DiagnosisSummary _diag(
  String id,
  String name,
  DateTime date, {
  double confidence = 0.92,
}) =>
    DiagnosisSummary(
      scanId: id,
      diseaseName: name,
      confidence: confidence,
      date: date,
    );

void main() {
  final fixedNow = DateTime(2026, 10, 20, 10, 0);

  // ---------------------------------------------------------------------------
  // 1. Unit Test – Logika Murni Form Record (monitoring_record_models.dart)
  // ---------------------------------------------------------------------------
  group('1. Unit Test Logika Murni Form Monitoring Record', () {
    test('suggestStatus mengembalikan Membaik, Memburuk, Tetap, dan null untuk scan pertama', () {
      final dPrev = fixedNow.subtract(const Duration(days: 10));
      final dCurr = fixedNow.subtract(const Duration(days: 2));

      final healthyPrev = _diag('s1', 'Sehat', dPrev);
      final infectedPrev = _diag('s2', 'Early Blight', dPrev);
      final healthyCurr = _diag('s3', 'Sehat', dCurr);
      final infectedCurr = _diag('s4', 'Late Blight', dCurr);

      // Terinfeksi -> Sehat => Membaik
      expect(suggestStatus(infectedPrev, healthyCurr), RecordStatus.improved);

      // Sehat -> Terinfeksi => Memburuk
      expect(suggestStatus(healthyPrev, infectedCurr), RecordStatus.worsened);

      // Terinfeksi -> Terinfeksi (atau Sehat -> Sehat) => Tetap
      expect(suggestStatus(infectedPrev, infectedCurr), RecordStatus.same);
      expect(suggestStatus(healthyPrev, healthyCurr), RecordStatus.same);

      // Pemeriksaan pertama (previous == null) => null
      expect(suggestStatus(null, infectedCurr), isNull);
      expect(suggestStatus(null, healthyCurr), isNull);
    });

    test('validateRecordForm memvalidasi status kosong, tanggal masa depan, dan input valid', () {
      // Status kosong
      expect(
        validateRecordForm(
          date: fixedNow,
          now: fixedNow,
          status: null,
        ),
        'Status perkembangan wajib dipilih.',
      );

      // Tanggal melewati hari ini
      expect(
        validateRecordForm(
          date: fixedNow.add(const Duration(days: 1)),
          now: fixedNow,
          status: RecordStatus.improved,
        ),
        'Tanggal pemeriksaan tidak boleh melewati hari ini.',
      );

      // Tanggal null
      expect(
        validateRecordForm(
          date: null,
          now: fixedNow,
          status: RecordStatus.improved,
        ),
        'Tanggal pemeriksaan wajib diisi.',
      );

      // Hari ini (jam lebih malam di hari yang sama tetap valid) & kemarin valid
      expect(
        validateRecordForm(
          date: DateTime(fixedNow.year, fixedNow.month, fixedNow.day, 23, 59),
          now: fixedNow,
          status: RecordStatus.same,
        ),
        isNull,
      );
      expect(
        validateRecordForm(
          date: fixedNow.subtract(const Duration(days: 3)),
          now: fixedNow,
          status: RecordStatus.worsened,
        ),
        isNull,
      );
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Widget Test – MonitoringRecordFormScreen (Tambah & Edit)
  // ---------------------------------------------------------------------------
  group('2. Widget Test MonitoringRecordFormScreen', () {
    const plantId = 'plant_cherry_a';

    MockDiagnosisRepository makeDiagnosisRepo() {
      return MockDiagnosisRepository(
        delay: Duration.zero,
        sampleHistories: {
          plantId: [
            // Terbaru: Scan #2 (Sehat, setelah Early Blight -> Membaik)
            _diag(
              'scan_002',
              'Sehat',
              fixedNow.subtract(const Duration(days: 2)),
            ),
            // Pertama: Scan #1 (Early Blight, tanpa pembanding)
            _diag(
              'scan_001',
              'Early Blight',
              fixedNow.subtract(const Duration(days: 12)),
            ),
          ],
        },
      );
    }

    Future<void> pumpForm(
      WidgetTester tester, {
      String? recordId,
      DateTime? initialDate,
      String? initialLinkedScanId,
      RecordStatus? initialStatus,
      DiagnosisRepositoryInterface? diagnosisRepo,
      MonitoringRecordRepositoryInterface? recordRepo,
      List<dynamic>? navigatorResults,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final result = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MonitoringRecordFormScreen(
                          plantId: plantId,
                          recordId: recordId,
                          initialDate: initialDate,
                          initialLinkedScanId: initialLinkedScanId,
                          initialStatus: initialStatus,
                          now: fixedNow,
                          plantRepository: const MockPlantRepository(
                            initialCount: 1,
                            delay: Duration.zero,
                          ),
                          diagnosisRepository:
                              diagnosisRepo ?? makeDiagnosisRepo(),
                          recordRepository: recordRepo ??
                              InMemoryMonitoringRecordRepository(
                                initialRecords: [],
                                delay: Duration.zero,
                              ),
                        ),
                      ),
                    );
                    navigatorResults?.add(result);
                  },
                  child: const Text('Buka Form'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();
    }

    testWidgets('mode tambah: judul, tombol, tanaman terkunci, tidak ada error awal',
        (tester) async {
      setPhoneSurface(tester);
      await pumpForm(tester);

      expect(find.text('Tambah Record Monitoring'), findsOneWidget);
      expect(find.text('Simpan Record'), findsOneWidget);
      expect(find.text('Batal'), findsOneWidget);
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Terkunci'), findsOneWidget);
      expect(find.text('Status perkembangan wajib dipilih.'), findsNothing);
    });

    testWidgets('Simpan tanpa status menampilkan error, tidak menyimpan, lalu hilang saat dipilih',
        (tester) async {
      setPhoneSurface(tester);
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [],
        delay: Duration.zero,
      );
      await pumpForm(tester, recordRepo: repo);

      await scrollAndTap(tester, find.text('Simpan Record'));

      expect(find.text('Status perkembangan wajib dipilih.'), findsOneWidget);
      expect(await repo.getRecords(plantId), isEmpty);

      // Pilih status -> pesan error langsung hilang
      await scrollAndTap(tester, find.byKey(const Key('record_form_status_field')));
      await scrollAndTap(tester, find.text('Tetap').last);

      expect(find.text('Status perkembangan wajib dipilih.'), findsNothing);
    });

    testWidgets('memilih pemeriksaan terkait mengisi status otomatis & scan pertama tidak mengisi',
        (tester) async {
      setPhoneSurface(tester);
      await pumpForm(tester);

      // Pilih Scan #1 (pemeriksaan pertama, tidak punya pembanding) -> status tetap kosong
      await scrollAndTap(tester, find.byKey(const Key('record_form_scan_field')));
      await scrollAndTap(tester, find.textContaining('Scan #1').last);
      expect(find.text('Pilih status perkembangan'), findsOneWidget);

      // Pilih Scan #2 (Early Blight -> Sehat) -> status otomatis terisi Membaik
      await scrollAndTap(tester, find.byKey(const Key('record_form_scan_field')));
      await scrollAndTap(tester, find.textContaining('Scan #2').last);
      expect(find.text('Membaik'), findsOneWidget);
    });

    testWidgets('status yang diubah manual tidak ditimpa saat memilih pemeriksaan lain',
        (tester) async {
      setPhoneSurface(tester);
      await pumpForm(tester);

      // Ubah status secara manual ke Memburuk
      await scrollAndTap(tester, find.byKey(const Key('record_form_status_field')));
      await scrollAndTap(tester, find.text('Memburuk').last);
      expect(find.text('Memburuk'), findsOneWidget);

      // Pilih Scan #2 (yang sarannya Membaik) -> status tetap Memburuk
      await scrollAndTap(tester, find.byKey(const Key('record_form_scan_field')));
      await scrollAndTap(tester, find.textContaining('Scan #2').last);

      expect(find.text('Memburuk'), findsOneWidget);
    });

    testWidgets('Simpan valid membuat record baru dan menutup halaman dengan hasil true',
        (tester) async {
      setPhoneSurface(tester);
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [],
        delay: Duration.zero,
      );
      final results = <dynamic>[];
      await pumpForm(tester, recordRepo: repo, navigatorResults: results);

      // Pilih pemeriksaan terkait Scan #2 -> otomatis status Membaik
      await scrollAndTap(tester, find.byKey(const Key('record_form_scan_field')));
      await scrollAndTap(tester, find.textContaining('Scan #2').last);

      await tester.ensureVisible(find.byKey(const Key('record_form_note_field')));
      await tester.enterText(
        find.byKey(const Key('record_form_note_field')),
        'Daun baru sehat',
      );
      await scrollAndTap(tester, find.text('Simpan Record'));

      expect(results, [true]);
      final saved = await repo.getRecords(plantId);
      expect(saved.length, 1);
      expect(saved.first.id, isNotEmpty);
      expect(saved.first.plantId, plantId);
      expect(saved.first.status, RecordStatus.improved);
      expect(saved.first.linkedScanId, 'scan_002');
      expect(saved.first.conditionLabel, 'Sehat');
      expect(saved.first.note, 'Daun baru sehat');
      expect(saved.first.createdAt, fixedNow);
    });

    testWidgets('mode edit terisi dan Simpan Perubahan memperbarui record yang sama (id tetap)',
        (tester) async {
      setPhoneSurface(tester);
      final originalCreated = DateTime(2026, 10, 5, 8, 30);
      final originalDate = DateTime(2026, 10, 10);
      final existing = MonitoringRecord(
        id: 'rec_edit_1',
        plantId: plantId,
        date: originalDate,
        note: 'Catatan lama',
        status: RecordStatus.worsened,
        linkedScanId: 'scan_001',
        conditionLabel: 'Early Blight',
        createdAt: originalCreated,
      );
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [existing],
        delay: Duration.zero,
      );
      final results = <dynamic>[];

      await pumpForm(
        tester,
        recordId: 'rec_edit_1',
        recordRepo: repo,
        navigatorResults: results,
      );

      expect(find.text('Edit Record Monitoring'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text(MonitoringDateHelper.formatShortDate(originalDate)),
          findsOneWidget);
      expect(find.textContaining('Scan #1'), findsOneWidget);
      expect(find.text('Memburuk'), findsOneWidget);
      expect(find.text('Catatan lama'), findsOneWidget);

      // Ubah status & catatan
      await scrollAndTap(tester, find.byKey(const Key('record_form_status_field')));
      await scrollAndTap(tester, find.text('Membaik').last);

      await tester.ensureVisible(find.byKey(const Key('record_form_note_field')));
      await tester.enterText(
        find.byKey(const Key('record_form_note_field')),
        'Catatan sesudah edit',
      );

      await scrollAndTap(tester, find.text('Simpan Perubahan'));

      expect(results, [true]);
      final updated = await repo.getRecord('rec_edit_1');
      expect(updated, isNotNull);
      expect(updated!.id, 'rec_edit_1');
      expect(updated.plantId, plantId);
      expect(updated.createdAt, originalCreated);
      expect(updated.status, RecordStatus.improved);
      expect(updated.note, 'Catatan sesudah edit');
    });

    testWidgets('mode edit: record tidak ditemukan menampilkan pesan & tombol Kembali',
        (tester) async {
      setPhoneSurface(tester);
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [],
        delay: Duration.zero,
      );
      final results = <dynamic>[];

      await pumpForm(
        tester,
        recordId: 'tidak_ada',
        recordRepo: repo,
        navigatorResults: results,
      );

      expect(find.text('Record tidak ditemukan'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);

      await tester.tap(find.text('Kembali'));
      await tester.pumpAndSettle();
      expect(results, [null]);
    });

    testWidgets('mode edit: pemeriksaan terkait hilang dari riwayat -> kolom terkait kosong',
        (tester) async {
      setPhoneSurface(tester);
      final existing = MonitoringRecord(
        id: 'rec_orphan_scan',
        plantId: plantId,
        date: fixedNow.subtract(const Duration(days: 1)),
        note: 'Scan terhapus',
        status: RecordStatus.same,
        linkedScanId: 'scan_sudah_dihapus',
        conditionLabel: 'Early Blight',
        createdAt: fixedNow.subtract(const Duration(days: 1)),
      );
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [existing],
        delay: Duration.zero,
      );

      await pumpForm(tester, recordId: 'rec_orphan_scan', recordRepo: repo);
      expect(find.text('Pilih dari riwayat scan tanaman ini'), findsOneWidget);
    });

    testWidgets('gagal menyimpan tetap di form dan menampilkan SnackBar error',
        (tester) async {
      setPhoneSurface(tester);
      final repo = _FailingSaveRecordRepo(initialRecords: []);
      await pumpForm(tester, recordRepo: repo);

      await scrollAndTap(tester, find.byKey(const Key('record_form_status_field')));
      await scrollAndTap(tester, find.text('Tetap').last);

      await scrollAndTap(tester, find.text('Simpan Record'));

      expect(find.byType(MonitoringRecordFormScreen), findsOneWidget);
      expect(find.text('Gagal menyimpan record. Coba lagi.'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Test Integrasi – Rekap, Detail Record, dan Perbandingan
  // ---------------------------------------------------------------------------
  group('3. Test Integrasi Form Monitoring Record', () {
    testWidgets('dari Rekap tambah record -> baris baru muncul & kartu hijau tidak berubah',
        (tester) async {
      setPhoneSurface(tester);
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [],
        delay: Duration.zero,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: RecapScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(
              initialCount: 4,
              delay: Duration.zero,
            ),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Pastikan kartu hijau awal tampil & daftar record masih kosong
      expect(find.text('REKAP EVALUASI PERKEMBANGAN'), findsOneWidget);
      expect(find.text('2 kali'), findsOneWidget);
      expect(find.text('MEMBAIK'), findsOneWidget);
      expect(find.text('Belum ada record monitoring'), findsOneWidget);

      // Tap "+ Tambah Record" pertama
      await scrollAndTap(tester, find.text('+ Tambah Record').first);
      expect(find.byType(MonitoringRecordFormScreen), findsOneWidget);

      // Isi status & catatan
      await scrollAndTap(tester, find.byKey(const Key('record_form_status_field')));
      await scrollAndTap(tester, find.text('Membaik').last);

      await tester.ensureVisible(find.byKey(const Key('record_form_note_field')));
      await tester.enterText(
        find.byKey(const Key('record_form_note_field')),
        'Record baru dari Rekap',
      );
      await scrollAndTap(tester, find.text('Simpan Record'));

      // Kembali ke Rekap: SnackBar tampil, baris baru muncul, kartu hijau tetap sama
      expect(find.byType(RecapScreen), findsOneWidget);
      expect(find.text('Record monitoring disimpan'), findsOneWidget);
      expect(find.text('Record baru dari Rekap'), findsOneWidget);
      expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(1));
      expect(find.text('2 kali'), findsOneWidget);
      expect(find.text('MEMBAIK'), findsOneWidget);
    });

    testWidgets('dari Detail Record edit catatan -> Detail menampilkan catatan baru',
        (tester) async {
      setPhoneSurface(tester);
      final recordDate = DateTime(2026, 10, 6);
      final repo = InMemoryMonitoringRecordRepository(
        delay: Duration.zero,
        initialRecords: [
          MonitoringRecord(
            id: 'rec_detail_edit',
            plantId: 'plant_cherry_a',
            date: recordDate,
            note: 'Catatan awal detail',
            status: RecordStatus.same,
            linkedScanId: null,
            createdAt: recordDate,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: RecordDetailScreen(
            recordId: 'rec_detail_edit',
            plantRepository: const MockPlantRepository(
              initialCount: 4,
              delay: Duration.zero,
            ),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Catatan awal detail'), findsOneWidget);

      await scrollAndTap(tester, find.text('Edit Record'));

      expect(find.byType(MonitoringRecordFormScreen), findsOneWidget);
      expect(find.text('Edit Record Monitoring'), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('record_form_note_field')));
      await tester.enterText(
        find.byKey(const Key('record_form_note_field')),
        'Catatan setelah diedit dari Detail',
      );
      await scrollAndTap(tester, find.text('Simpan Perubahan'));

      expect(find.byType(RecordDetailScreen), findsOneWidget);
      expect(find.text('Perubahan disimpan'), findsOneWidget);
      expect(find.text('Catatan setelah diedit dari Detail'), findsOneWidget);
    });

    testWidgets('dari Perbandingan Simpan ke Rekap membuka form dengan data terisi',
        (tester) async {
      setPhoneSurface(tester);
      final repo = InMemoryMonitoringRecordRepository(
        initialRecords: [],
        delay: Duration.zero,
      );
      final diagRepo = MockDiagnosisRepository(delay: Duration.zero);
      final history = await diagRepo.getDiagnosisHistory('plant_cherry_a');
      final newestDate = history.first.date;

      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(
              initialCount: 4,
              delay: Duration.zero,
            ),
            diagnosisRepository: diagRepo,
            recordRepository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Simpan ke Rekap Perkembangan'));

      expect(find.byType(MonitoringRecordFormScreen), findsOneWidget);
      expect(find.text('Tambah Record Monitoring'), findsOneWidget);
      expect(
        find.text(MonitoringDateHelper.formatShortDate(newestDate)),
        findsOneWidget,
      );
      expect(find.textContaining('Scan #2'), findsOneWidget);
      expect(find.text('Membaik'), findsOneWidget);
    });
  });
}
