import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mytimo/screens/monitoring/models/diagnosis_summary.dart';
import 'package:mytimo/screens/monitoring/models/monitoring_record_models.dart';
import 'package:mytimo/screens/monitoring/models/progress_trend.dart';
import 'package:mytimo/screens/monitoring/recap_screen.dart';
import 'package:mytimo/screens/monitoring/repositories/diagnosis_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/monitoring_record_repository_interface.dart';
import 'package:mytimo/screens/monitoring/repositories/plant_repository_interface.dart';
import 'package:mytimo/screens/monitoring/widgets/delete_record_dialog.dart';
import 'package:mytimo/screens/monitoring/widgets/monitoring_date_helper.dart';
import 'helpers/phone_surface.dart';

DiagnosisSummary diag(String id, String name, double conf, DateTime date) =>
    DiagnosisSummary(scanId: id, diseaseName: name, confidence: conf, date: date);

MonitoringRecord rec(String id, String plant, DateTime date, RecordStatus s,
        {DateTime? createdAt, String note = 'Catatan contoh'}) =>
    MonitoringRecord(
      id: id,
      plantId: plant,
      date: date,
      note: note,
      status: s,
      createdAt: createdAt ?? date,
    );

class _FailingDeleteRepo extends InMemoryMonitoringRecordRepository {
  _FailingDeleteRepo({super.initialRecords}) : super(delay: Duration.zero);
  @override
  Future<void> deleteRecord(String id) async {
    throw Exception('gagal');
  }
}

void main() {
  group('1. Unit buildProgressSummary', () {
    final d0 = DateTime(2026, 10, 1);
    test('riwayat kosong', () {
      final s = buildProgressSummary(const []);
      expect(s.totalExaminations, 0);
      expect(s.initialCondition, isNull);
      expect(s.latestCondition, isNull);
      expect(s.detectedDiseases, isEmpty);
      expect(s.overallTrend, isNull);
    });

    test('1 pemeriksaan: tanpa tren', () {
      final s = buildProgressSummary([diag('a', 'Early Blight', 0.9, d0)]);
      expect(s.totalExaminations, 1);
      expect(s.initialCondition, 'Bercak Kering (Early Blight)');
      expect(s.latestCondition, 'Bercak Kering (Early Blight)');
      expect(s.overallTrend, isNull);
    });

    test('membaik, memburuk, tetap (input terbaru di atas)', () {
      final improved = buildProgressSummary([
        diag('b', 'Sehat', 0.9, d0.add(const Duration(days: 5))),
        diag('a', 'Late Blight', 0.9, d0),
      ]);
      expect(improved.overallTrend, ProgressTrend.improved);
      expect(improved.initialCondition, 'Hawar Daun (Late Blight)');
      expect(improved.latestCondition, 'Sehat');

      final worsened = buildProgressSummary([
        diag('b', 'Late Blight', 0.9, d0.add(const Duration(days: 5))),
        diag('a', 'Sehat', 0.9, d0),
      ]);
      expect(worsened.overallTrend, ProgressTrend.worsened);

      final same = buildProgressSummary([
        diag('b', 'Late Blight', 0.9, d0.add(const Duration(days: 5))),
        diag('a', 'Late Blight', 0.8, d0),
      ]);
      expect(same.overallTrend, ProgressTrend.same);
    });

    test('penyakit berulang tidak duplikat & urut kemunculan pertama', () {
      final s = buildProgressSummary([
        diag('d', 'Late Blight', 0.9, d0.add(const Duration(days: 3))),
        diag('c', 'Sehat', 0.9, d0.add(const Duration(days: 2))),
        diag('b', 'Late Blight', 0.9, d0.add(const Duration(days: 1))),
        diag('a', 'Early Blight', 0.9, d0),
      ]);
      expect(s.detectedDiseases,
          ['Bercak Kering (Early Blight)', 'Hawar Daun (Late Blight)']);
      expect(s.totalExaminations, 4);
    });

    test('tidak pernah terinfeksi -> daftar kosong', () {
      final s = buildProgressSummary([
        diag('b', 'Sehat', 0.9, d0.add(const Duration(days: 1))),
        diag('a', 'Sehat', 0.9, d0),
      ]);
      expect(s.detectedDiseases, isEmpty);
    });
  });

  group('2. Unit record, repository, tanggal', () {
    test('sortRecordsNewestFirst stabil untuk tanggal sama (createdAt)', () {
      final d = DateTime(2026, 10, 6);
      final older = rec('x', 'p', d, RecordStatus.same, createdAt: DateTime(2026, 10, 6, 8));
      final newer = rec('y', 'p', d, RecordStatus.same, createdAt: DateTime(2026, 10, 6, 9));
      final latest = rec('z', 'p', DateTime(2026, 10, 7), RecordStatus.same);
      final sorted = sortRecordsNewestFirst([older, latest, newer]);
      expect(sorted.map((r) => r.id), ['z', 'y', 'x']);
    });

    test('CRUD InMemoryMonitoringRecordRepository', () async {
      final repo = InMemoryMonitoringRecordRepository(initialRecords: []);
      final r = rec('1', 'p1', DateTime(2026, 10, 6), RecordStatus.improved);
      await repo.createRecord(r);
      expect((await repo.getRecords('p1')).length, 1);
      expect((await repo.getRecord('1'))!.note, 'Catatan contoh');
      await repo.updateRecord(r.copyWith(note: 'Baru'));
      expect((await repo.getRecord('1'))!.note, 'Baru');
      await repo.deleteRecord('1');
      expect(await repo.getRecord('1'), isNull);
      await repo.deleteRecord('tidak-ada'); // tidak melempar error
      expect(await repo.getRecords('p1'), isEmpty);
    });

    test('mock default: Cherry 3, Roma 2, Servo 0, Mawar 0', () async {
      final repo = InMemoryMonitoringRecordRepository();
      expect((await repo.getRecords('plant_cherry_a')).length, 3);
      expect((await repo.getRecords('plant_roma_b')).length, 2);
      expect(await repo.getRecords('plant_servo_b'), isEmpty);
      expect(await repo.getRecords('plant_mawar_c'), isEmpty);
    });

    test('formatLongDate', () {
      expect(MonitoringDateHelper.formatLongDate(DateTime(2026, 10, 6)), '06 Oktober 2026');
    });
  });

  group('3. Widget RecapScreen', () {
    final date1 = DateTime(2026, 10, 6);
    final date2 = DateTime(2026, 10, 3);

    InMemoryMonitoringRecordRepository makeRepo({bool failing = false}) {
      final list = [
        rec('r1', 'plant_cherry_a', date1, RecordStatus.improved, note: 'Bercak mengecil'),
        rec('r2', 'plant_cherry_a', date2, RecordStatus.worsened, note: 'Bercak aktif meluas'),
      ];
      return failing
          ? _FailingDeleteRepo(initialRecords: list)
          : InMemoryMonitoringRecordRepository(
              initialRecords: list,
              delay: Duration.zero,
            );
    }

    Future<void> pump(
      WidgetTester tester, {
      String plantId = 'plant_cherry_a',
      InMemoryMonitoringRecordRepository? repo,
      Future<void> Function(String)? onAdd,
    }) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: RecapScreen(
            plantId: plantId,
            plantRepository: const MockPlantRepository(initialCount: 4, delay: Duration.zero),
            diagnosisRepository: MockDiagnosisRepository(delay: Duration.zero),
            recordRepository: repo ?? makeRepo(),
            onAddRecord: onAdd,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('daftar sama dengan repository, label kartu hijau benar & berbeda',
        (tester) async {
      await pump(tester);
      expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(2));
      expect(find.text('06 Okt 2026'), findsOneWidget);
      expect(find.text('Parah'), findsNothing);

      expect(find.text('REKAP EVALUASI PERKEMBANGAN'), findsOneWidget);
      expect(find.text('Kondisi awal'), findsOneWidget);
      expect(find.text('Kondisi terakhir'), findsOneWidget);
      expect(find.text('Penyakit terdeteksi'), findsOneWidget);
      expect(find.text('Total pemeriksaan'), findsOneWidget);
      expect(find.text('2 kali'), findsOneWidget);
      expect(find.text('MEMBAIK'), findsOneWidget);
      expect(find.textContaining('Tomat Cherry Blok A ('), findsOneWidget);
    });

    testWidgets('menu aksi menampilkan tiga pilihan', (tester) async {
      await pump(tester);
      await scrollAndTap(tester, find.byIcon(Icons.more_vert_rounded).first);
      expect(find.text('Lihat Detail'), findsOneWidget);
      expect(find.text('Edit Record'), findsOneWidget);
      expect(find.text('Hapus Record'), findsOneWidget);
    });

    testWidgets('Hapus: dialog tanggal penuh, Batal tidak menghapus', (tester) async {
      await pump(tester);
      await scrollAndTap(tester, find.byIcon(Icons.more_vert_rounded).first);
      await tester.tap(find.text('Hapus Record'));
      await tester.pumpAndSettle();

      expect(find.byType(DeleteRecordDialog), findsOneWidget);
      expect(find.text('Hapus Record Monitoring?'), findsOneWidget);
      expect(find.text('06 Oktober 2026'), findsOneWidget);

      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(DeleteRecordDialog), findsNothing);
      expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(2));
    });

    testWidgets('Hapus menghilangkan baris, SnackBar, ringkasan tetap', (tester) async {
      await pump(tester);
      await scrollAndTap(tester, find.byIcon(Icons.more_vert_rounded).first);
      await tester.tap(find.text('Hapus Record'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.byType(DeleteRecordDialog), findsNothing);
      expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(1));
      expect(find.text('06 Okt 2026'), findsNothing);
      expect(find.text('Record monitoring dihapus'), findsOneWidget);
      expect(find.text('2 kali'), findsOneWidget);
      expect(find.text('MEMBAIK'), findsOneWidget);
    });

    testWidgets('Hapus gagal: dialog tetap terbuka & data tidak berubah', (tester) async {
      await pump(tester, repo: makeRepo(failing: true));
      await scrollAndTap(tester, find.byIcon(Icons.more_vert_rounded).first);
      await tester.tap(find.text('Hapus Record'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();

      expect(find.byType(DeleteRecordDialog), findsOneWidget);
      expect(find.text('Gagal menghapus record. Coba lagi.'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.more_vert_rounded), findsNWidgets(2));
    });

    testWidgets('state kosong & chip tren tidak tampil untuk 1 pemeriksaan', (tester) async {
      await pump(tester, plantId: 'plant_servo_b');
      expect(find.text('Belum ada record monitoring'), findsOneWidget);
      expect(find.text('Catat perkembangan tanaman setelah pemeriksaan atau penanganan.'),
          findsOneWidget);
      expect(find.text('+ Tambah Record'), findsNWidgets(2));
      expect(find.text('1 kali'), findsOneWidget);
      expect(find.text('MEMBAIK'), findsNothing);
      expect(find.text('MEMBURUK'), findsNothing);
      expect(find.text('TETAP'), findsNothing);
    });

    testWidgets('tanaman tanpa pemeriksaan: "Belum ada pemeriksaan"', (tester) async {
      await pump(tester, plantId: 'plant_mawar_c');
      expect(find.text('Belum ada pemeriksaan'), findsOneWidget);
    });

    testWidgets('tombol Tambah memanggil callback', (tester) async {
      String? added;
      await pump(tester, onAdd: (id) async => added = id);
      await scrollAndTap(tester, find.text('+ Tambah Record'));
      expect(added, 'plant_cherry_a');
    });
  });
}
