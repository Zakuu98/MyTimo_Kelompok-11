import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mytimo/providers/navigation_provider.dart';
import 'package:mytimo/providers/plant_provider.dart';
import 'package:mytimo/screens/scan/edit_scan_note_screen.dart';
import 'package:mytimo/screens/scan/scan_history_screen.dart';

void main() {
  Widget buildTestableEditScanNoteScreen({
    ScanHistoryItem? item,
    String? plantName,
    String? initialDate,
    String? initialRelatedInspection,
    String? initialLocation,
    String? initialNotes,
    Size screenSize = const Size(390, 844),
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => PlantProvider()),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: screenSize,
          padding: const EdgeInsets.only(top: 44, bottom: 34),
        ),
        child: MaterialApp(
          home: EditScanNoteScreen(
            item: item,
            plantName: plantName,
            initialDate: initialDate,
            initialRelatedInspection: initialRelatedInspection,
            initialLocation: initialLocation,
            initialNotes: initialNotes,
          ),
        ),
      ),
    );
  }

  group('EditScanNoteScreen Figma edit_catatan_riwayat Tests', () {
    testWidgets('Renders all Figma edit_catatan_riwayat UI elements on 390x844',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen());
      await tester.pump();

      expect(find.text('Ubah Catatan Riwayat'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

      expect(find.text('Tanaman'), findsWidgets);
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Terkunci'), findsNothing);

      expect(find.text('Tanggal Pemeriksaan *'), findsOneWidget);
      expect(find.text('11 November 2026'), findsOneWidget);

      expect(find.text('Pemeriksaan terkait (opsional)'), findsOneWidget);
      expect(
        find.text('Pilih dari riwayat scan tanaman ini'),
        findsOneWidget,
      );

      expect(find.text('Lokasi / Keterangan *'), findsOneWidget);
      expect(find.text('Lahan Timur - Bedeng 02'), findsOneWidget);

      expect(find.text('Catatan Awal'), findsOneWidget);
      expect(
        find.text('Bibit semai 25 hari, media tanah kompos organik.'),
        findsOneWidget,
      );

      expect(find.text('Simpan Data Tanaman'), findsOneWidget);

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Pindai'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Monitor'), findsOneWidget);
    });

    testWidgets(
        'Renders cleanly without overflow on compact 360x640 mobile screen',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen(
        screenSize: const Size(360, 640),
      ));
      await tester.pump();

      expect(find.text('Ubah Catatan Riwayat'), findsOneWidget);
      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Simpan Data Tanaman'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Tanaman field is read-only and cannot be edited by user',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen());
      await tester.pump();

      await tester.tap(find.text('Tomat Cherry Blok A'));
      await tester.pump();

      expect(find.text('Tomat Cherry Blok A'), findsOneWidget);
      expect(find.text('Terkunci'), findsNothing);
    });

    testWidgets(
        'Editing fields and tapping "Simpan Data Tanaman" saves data and shows feedback',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen());
      await tester.pump();

      final locationField = find.widgetWithText(TextField, 'Lahan Timur - Bedeng 02');
      expect(locationField, findsOneWidget);
      await tester.enterText(locationField, 'Lahan Barat - Bedeng 05');
      await tester.pump();

      await tester.tap(find.text('Simpan Data Tanaman'));
      await tester.pump();

      expect(
        find.text('Data catatan riwayat berhasil disimpan!'),
        findsOneWidget,
      );
    });

    testWidgets(
        'Empty location field shows validation snackbar error',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen());
      await tester.pump();

      final locationField = find.widgetWithText(TextField, 'Lahan Timur - Bedeng 02');
      await tester.enterText(locationField, '');
      await tester.pump();

      await tester.tap(find.text('Simpan Data Tanaman'));
      await tester.pump();

      expect(
        find.text('Lokasi / Keterangan tidak boleh kosong!'),
        findsWidgets,
      );
    });

    testWidgets('Empty date field shows validation error', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen(initialDate: ''));
      await tester.pump();

      await tester.tap(find.text('Simpan Data Tanaman'));
      await tester.pump();

      expect(
        find.text('Tanggal pemeriksaan wajib diisi!'),
        findsWidgets,
      );
    });

    testWidgets('Empty notes field shows validation error', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildTestableEditScanNoteScreen(initialNotes: ''));
      await tester.pump();

      await tester.tap(find.text('Simpan Data Tanaman'));
      await tester.pump();

      expect(
        find.text('Catatan awal tidak boleh kosong!'),
        findsWidgets,
      );
    });
  });
}
