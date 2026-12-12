import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/monitoring_record_models.dart';
import 'package:mytimo/screens/monitoring/models/plant_summary.dart';
import 'package:mytimo/screens/monitoring/models/record_detail_models.dart';
import 'package:mytimo/screens/monitoring/recap_screen.dart';
import 'package:mytimo/screens/monitoring/record_detail_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/monitoring_record_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/widgets/delete_record_dialog.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_sub_header.dart';
import 'helpers/phone_surface.dart';

void main() {
  // ---------------------------------------------------------------------------
  // 1. Unit Test – Logika Murni Detail Record (record_detail_models.dart & repo)
  // ---------------------------------------------------------------------------
  group('1. Unit Test Logika Murni Detail Record', () {
    final fixedDate = DateTime(2026, 10, 6);
    const plant = PlantSummary(id: 'p1', name: 'Tomat Cherry Blok A', isActive: true);
    final recordLinked = MonitoringRecord(
      id: 'rec_1',
      plantId: 'p1',
      date: fixedDate,
      note: 'Bercak berkurang',
      status: RecordStatus.improved,
      linkedScanId: 'scan_003',
      conditionLabel: 'Sehat',
      createdAt: fixedDate,
    );
    final recordUnlinked = MonitoringRecord(
      id: 'rec_2',
      plantId: 'p1',
      date: fixedDate,
      note: 'Pantau manual',
      status: RecordStatus.same,
      linkedScanId: null,
      conditionLabel: null,
      createdAt: fixedDate,
    );
    final diag = DiagnosisSummary(
      scanId: 'scan_003',
      diseaseName: 'Sehat',
      confidence: 0.98,
      date: fixedDate,
    );

    test('resolveDetailRows menentukan baris tampil dengan dan tanpa diagnosis', () {
      final withDiag = RecordDetailData(
        record: recordLinked,
        plant: plant,
        diagnosis: diag,
      );
      expect(withDiag.hasLinkedExamination, isTrue);
      expect(
        resolveDetailRows(withDiag),
        equals([
          RecordDetailRow.date,
          RecordDetailRow.disease,
          RecordDetailRow.confidence,
          RecordDetailRow.validation,
          RecordDetailRow.progress,
        ]),
      );

      final withoutDiag = RecordDetailData(
        record: recordUnlinked,
        plant: plant,
        diagnosis: null,
      );
      expect(withoutDiag.hasLinkedExamination, isFalse);
      expect(
        resolveDetailRows(withoutDiag),
        equals([
          RecordDetailRow.date,
          RecordDetailRow.progress,
        ]),
      );
    });

    test('recordStatusLabel mengembalikan Membaik, Memburuk, Tetap', () {
      expect(recordStatusLabel(RecordStatus.improved), equals('Membaik'));
      expect(recordStatusLabel(RecordStatus.worsened), equals('Memburuk'));
      expect(recordStatusLabel(RecordStatus.same), equals('Tetap'));
    });

    test('getDiagnosisByScanId menemukan diagnosis dan null bila tidak ditemukan', () async {
      final repo = MockDiagnosisRepository();
      final found = await repo.getDiagnosisByScanId('scan_003');
      expect(found, isNotNull);
      expect(found!.scanId, equals('scan_003'));
      expect(found.diseaseName, equals('Sehat'));

      final notFound = await repo.getDiagnosisByScanId('scan_tidak_ada');
      expect(notFound, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // 2. Widget Test – RecordDetailScreen (Halaman 31e_Detail_Record)
  // ---------------------------------------------------------------------------
  group('2. Widget Test RecordDetailScreen (Halaman 31e_Detail_Record)', () {
    final dateLinked = DateTime(2026, 10, 6);
    final dateUnlinked = DateTime(2026, 10, 3);
    final dateEmptyNote = DateTime(2026, 10, 1);

    final sampleRecords = [
      MonitoringRecord(
        id: 'rec_linked',
        plantId: 'plant_cherry_a',
        date: dateLinked,
        note: 'Daun baru muncul segar setelah pemangkasan.',
        status: RecordStatus.improved,
        linkedScanId: 'scan_003',
        conditionLabel: 'Sehat',
        createdAt: dateLinked,
      ),
      MonitoringRecord(
        id: 'rec_unlinked',
        plantId: 'plant_cherry_a',
        date: dateUnlinked,
        note: 'Pengamatan rutin tanpa pemindaian.',
        status: RecordStatus.same,
        linkedScanId: null,
        conditionLabel: 'Pemulihan',
        createdAt: dateUnlinked,
      ),
      MonitoringRecord(
        id: 'rec_empty_note',
        plantId: 'plant_cherry_a',
        date: dateEmptyNote,
        note: '   ',
        status: RecordStatus.worsened,
        linkedScanId: 'scan_001',
        conditionLabel: 'Early Blight',
        createdAt: dateEmptyNote,
      ),
    ];

    InMemoryMonitoringRecordRepository makeRecordRepo() =>
        InMemoryMonitoringRecordRepository(
          initialRecords: sampleRecords,
          delay: Duration.zero,
        );

    testWidgets('1. Menampilkan nilai record & diagnosis terkait (termasuk foto & validasi)',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: RecordDetailScreen(
            recordId: 'rec_linked',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: makeRecordRepo(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MonitoringSubHeader), findsOneWidget);
      expect(find.text('Detail Record'), findsOneWidget);

      // Kartu tanaman
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.textContaining('HST'), findsOneWidget);
      expect(find.text('Aktif Pantau'), findsOneWidget);

      // Foto tampil (placeholder karena photoPath null)
      expect(find.byKey(const Key('record_detail_photo')), findsOneWidget);

      // Baris detail
      expect(find.text('Tanggal pemeriksaan'), findsOneWidget);
      expect(find.text('06 Oktober 2026'), findsOneWidget);
      expect(find.text('Penyakit'), findsOneWidget);
      expect(find.text('Sehat'), findsOneWidget);
      expect(find.text('Confidence'), findsOneWidget);
      expect(find.text('98%'), findsOneWidget);
      expect(find.text('Status validasi'), findsOneWidget);
      expect(find.text('Valid'), findsOneWidget);
      expect(find.text('Status perkembangan'), findsOneWidget);
      expect(find.text('Membaik'), findsOneWidget);

      // Catatan & tanpa teks keparahan
      expect(find.text('Daun baru muncul segar setelah pemangkasan.'), findsOneWidget);
      expect(find.text('Parah'), findsNothing);
      expect(find.text('Sedang'), findsNothing);
    });

    testWidgets(
        '2. Record tidak terkait pemeriksaan menyembunyikan foto serta baris Penyakit, Confidence, Validasi',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: RecordDetailScreen(
            recordId: 'rec_unlinked',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: makeRecordRepo(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('record_detail_photo')), findsNothing);
      expect(find.text('Penyakit'), findsNothing);
      expect(find.text('Confidence'), findsNothing);
      expect(find.text('Status validasi'), findsNothing);

      expect(find.text('03 Oktober 2026'), findsOneWidget);
      expect(find.text('Tidak terkait pemeriksaan'), findsOneWidget);
      expect(find.text('Kondisi'), findsOneWidget);
      expect(find.text('Pemulihan'), findsOneWidget);
      expect(find.text('Tetap'), findsOneWidget);
    });

    testWidgets('3. Catatan kosong menampilkan "Tidak ada catatan"', (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: RecordDetailScreen(
            recordId: 'rec_empty_note',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: makeRecordRepo(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tidak ada catatan'), findsOneWidget);
    });

    testWidgets(
        '4. Hapus -> dialog -> Hapus menutup halaman dengan hasil true & record hilang; Batal tidak menghapus',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      final repo = makeRecordRepo();
      bool? popResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  popResult = await Navigator.push<bool>(
                    ctx,
                    MaterialPageRoute(
                      builder: (_) => RecordDetailScreen(
                        recordId: 'rec_linked',
                        plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
                        diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
                        recordRepository: repo,
                      ),
                    ),
                  );
                },
                child: const Text('Buka Detail'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Buka Detail'));
      await tester.pumpAndSettle();

      // Uji Batal terlebih dahulu
      await scrollAndTap(tester, find.text('Hapus'));
      expect(find.byType(DeleteRecordDialog), findsOneWidget);

      await scrollAndTap(tester, find.text('Batal'));
      expect(find.byType(DeleteRecordDialog), findsNothing);
      expect(find.byType(RecordDetailScreen), findsOneWidget);
      expect(await repo.getRecord('rec_linked'), isNotNull);

      // Uji Konfirmasi Hapus
      await scrollAndTap(tester, find.text('Hapus'));
      await scrollAndTap(
        tester,
        find.descendant(
          of: find.byType(DeleteRecordDialog),
          matching: find.text('Hapus'),
        ),
      );

      expect(find.byType(RecordDetailScreen), findsNothing);
      expect(popResult, isTrue);
      expect(await repo.getRecord('rec_linked'), isNull);
    });

    testWidgets('5. Edit Record memanggil callback dengan record yang benar',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      MonitoringRecord? editedRecord;

      await tester.pumpWidget(
        MaterialApp(
          home: RecordDetailScreen(
            recordId: 'rec_linked',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: makeRecordRepo(),
            onEditRecord: (record) async {
              editedRecord = record;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Edit Record'));

      expect(editedRecord, isNotNull);
      expect(editedRecord!.id, equals('rec_linked'));
    });

    testWidgets('6. State "Record tidak ditemukan" untuk id yang tidak ada',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: RecordDetailScreen(
            recordId: 'id_tidak_dikenal',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: makeRecordRepo(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Record tidak ditemukan'), findsOneWidget);
      expect(find.text('Record ini mungkin sudah dihapus.'), findsOneWidget);
      expect(find.text('Kembali'), findsOneWidget);
    });
  });

  // ---------------------------------------------------------------------------
  // 3. Integrasi RekapScreen -> RecordDetailScreen (Tap Baris & Menu Lihat Detail)
  // ---------------------------------------------------------------------------
  group('3. Integrasi Navigasi dari RecapScreen ke RecordDetailScreen', () {
    testWidgets(
        'Mengetuk baris dan "Lihat Detail" membuka RecordDetailScreen, serta hapus menampilkan SnackBar & menghapus baris',
        (WidgetTester tester) async {
      setPhoneSurface(tester);
      final repo = InMemoryMonitoringRecordRepository(
        delay: Duration.zero,
        initialRecords: [
          MonitoringRecord(
            id: 'rec_1',
            plantId: 'plant_cherry_a',
            date: DateTime(2026, 10, 6),
            note: 'Bercak mengecil',
            status: RecordStatus.improved,
            linkedScanId: 'scan_003',
            conditionLabel: 'Sehat',
            createdAt: DateTime(2026, 10, 6),
          ),
          MonitoringRecord(
            id: 'rec_2',
            plantId: 'plant_cherry_a',
            date: DateTime(2026, 10, 3),
            note: 'Pantauan awal',
            status: RecordStatus.same,
            linkedScanId: null,
            createdAt: DateTime(2026, 10, 3),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: RecapScreen(
            plantId: 'plant_cherry_a',
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap baris record kedua ("Pantauan awal") -> buka Detail Record -> lalu kembali
      await scrollAndTap(tester, find.text('Pantauan awal'));
      expect(find.byType(RecordDetailScreen), findsOneWidget);
      expect(find.text('03 Oktober 2026'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(RecordDetailScreen),
          matching: find.byIcon(Icons.arrow_back_rounded),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RecapScreen), findsOneWidget);

      // 2. Buka via menu titik tiga -> "Lihat Detail" -> Hapus dari Detail
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat Detail'));
      await tester.pumpAndSettle();

      expect(find.byType(RecordDetailScreen), findsOneWidget);
      expect(find.text('06 Oktober 2026'), findsOneWidget);

      await tester.ensureVisible(find.text('Hapus'));
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(DeleteRecordDialog),
          matching: find.text('Hapus'),
        ),
      );
      await tester.pumpAndSettle();

      // Kembali ke Rekap, tampil SnackBar & baris 06 Okt 2026 hilang
      expect(find.byType(RecapScreen), findsOneWidget);
      expect(find.text('Record monitoring dihapus'), findsOneWidget);
      expect(find.text('06 Okt 2026'), findsNothing);
      expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(1));
    });
  });
}
