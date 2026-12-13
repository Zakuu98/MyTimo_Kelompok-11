import 'dart:io';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../screens/monitoring/models/monitoring_record_models.dart';
import '../screens/monitoring/models/progress_trend.dart';
import '../screens/monitoring/widgets/monitoring_date_helper.dart';

class RecapPdfSaveResult {
  final String fileName;
  final String contentUri;
  final String cachePath;
  final String displayLocation;
  final int byteLength;

  const RecapPdfSaveResult({
    required this.fileName,
    required this.contentUri,
    required this.cachePath,
    required this.displayLocation,
    required this.byteLength,
  });
}

/// Service pembangkit dan penyimpan Laporan Rekap Perkembangan Tanaman (PDF)
/// menggunakan data SQLite/repository milik tanaman yang sedang dipilih.
class RecapPdfService {
  RecapPdfService._();

  static const MethodChannel _channel = MethodChannel('com.example.mytimo/pdf');

  static String _asciiSafe(String text) {
    return text
        .replaceAll('\u2022', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u2026', '...');
  }

  static String buildFileName(String plantName, DateTime timestamp) {
    final slug = plantName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final safeSlug = slug.isEmpty ? 'tanaman' : slug;
    final y = timestamp.year.toString();
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    return 'rekap_${safeSlug}_$y$m${d}_$hh$mm.pdf';
  }

  static Future<Uint8List> buildRecapPdfBytes({
    required String plantName,
    int? ageHst,
    required ProgressSummary summary,
    required List<MonitoringRecord> records,
    DateTime? generatedAt,
  }) async {
    final now = generatedAt ?? DateTime.now();
    final doc = pw.Document(
      title: _asciiSafe('Rekap Perkembangan - $plantName'),
      author: 'MyTimo',
    );

    final sortedRecords = List<MonitoringRecord>.from(records)
      ..sort((a, b) => b.date.compareTo(a.date));

    final plantTitle =
        ageHst != null ? '$plantName ($ageHst HST)' : plantName;
    final initialCondition =
        summary.initialCondition ?? 'Belum ada pemeriksaan';
    final latestCondition =
        summary.latestCondition ?? 'Belum ada pemeriksaan';
    final detectedText = summary.detectedDiseases.isEmpty
        ? 'Tidak ada penyakit / Sehat'
        : summary.detectedDiseases.join(', ');
    final trendText =
        summary.overallTrend?.statusTitle ?? 'Belum cukup data tren';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#0F5132'),
              borderRadius: pw.BorderRadius.circular(10),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'MYTIMO - LAPORAN REKAP PERKEMBANGAN TANAMAN',
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 6),
                pw.Text(
                  _asciiSafe(plantTitle),
                  style: pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  _asciiSafe(
                    'Dicetak: ${MonitoringDateHelper.formatDateWithTime(now)} WIB',
                  ),
                  style: pw.TextStyle(
                    color: PdfColor.fromHex('#D1FAE5'),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 18),
          pw.Text(
            'Ringkasan Evaluasi Diagnosis',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#111827'),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColor.fromHex('#D1D5DB')),
            columnWidths: const {
              0: pw.FlexColumnWidth(2),
              1: pw.FlexColumnWidth(3),
            },
            children: [
              _summaryRow('Nama Tanaman', plantTitle),
              _summaryRow(
                'Total Pemeriksaan',
                '${summary.totalExaminations} pemeriksaan',
              ),
              _summaryRow('Kondisi Awal', initialCondition),
              _summaryRow('Kondisi Terakhir', latestCondition),
              _summaryRow('Tren Keseluruhan', trendText),
              _summaryRow('Penyakit Terdeteksi', detectedText),
            ],
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'Riwayat Monitoring & Catatan Lapangan (${sortedRecords.length})',
            style: pw.TextStyle(
              fontSize: 13,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#111827'),
            ),
          ),
          pw.SizedBox(height: 8),
          if (sortedRecords.isEmpty)
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.all(14),
              decoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#F9FAFB'),
                border: pw.Border.all(color: PdfColor.fromHex('#E5E7EB')),
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Text(
                'Belum ada catatan monitoring perkembangan tersimpan untuk tanaman ini.',
                style: const pw.TextStyle(fontSize: 11),
              ),
            )
          else
            ...sortedRecords.map((record) {
              final dateStr = MonitoringDateHelper.formatFullDate(record.date);
              final cond = record.conditionLabel != null &&
                      record.conditionLabel!.trim().isNotEmpty
                  ? ' | Kondisi: ${record.conditionLabel}'
                  : '';
              return pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  border: pw.Border.all(color: PdfColor.fromHex('#D1D5DB')),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          _asciiSafe(dateStr),
                          style: pw.TextStyle(
                            fontSize: 10.5,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromHex('#1F2937'),
                          ),
                        ),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: PdfColor.fromHex('#E8F5E9'),
                            borderRadius: pw.BorderRadius.circular(10),
                          ),
                          child: pw.Text(
                            _asciiSafe(record.status.label),
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColor.fromHex('#1B5E20'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (cond.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        _asciiSafe(cond.replaceFirst(' | ', '')),
                        style: pw.TextStyle(
                          fontSize: 10,
                          color: PdfColor.fromHex('#4B5563'),
                        ),
                      ),
                    ],
                    pw.SizedBox(height: 6),
                    pw.Text(
                      _asciiSafe(record.note),
                      style: const pw.TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );

    return doc.save();
  }

  static pw.TableRow _summaryRow(String label, String value) {
    return pw.TableRow(
      children: [
        pw.Container(
          color: PdfColor.fromHex('#F3F4F6'),
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            _asciiSafe(label),
            style: pw.TextStyle(
              fontSize: 10.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromHex('#374151'),
            ),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          child: pw.Text(
            _asciiSafe(value),
            style: pw.TextStyle(
              fontSize: 10.5,
              color: PdfColor.fromHex('#111827'),
            ),
          ),
        ),
      ],
    );
  }

  static Future<RecapPdfSaveResult> generateAndSavePdf({
    required String plantName,
    int? ageHst,
    required ProgressSummary summary,
    required List<MonitoringRecord> records,
    DateTime? generatedAt,
  }) async {
    final now = generatedAt ?? DateTime.now();
    final bytes = await buildRecapPdfBytes(
      plantName: plantName,
      ageHst: ageHst,
      summary: summary,
      records: records,
      generatedAt: now,
    );
    final fileName = buildFileName(plantName, now);

    if (Platform.isAndroid) {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'savePdfToDownloads',
        {'bytes': bytes, 'fileName': fileName},
      );
      if (raw != null) {
        return RecapPdfSaveResult(
          fileName: (raw['fileName'] as String?) ?? fileName,
          contentUri: (raw['contentUri'] as String?) ?? '',
          cachePath: (raw['cachePath'] as String?) ?? '',
          displayLocation:
              (raw['displayLocation'] as String?) ?? 'Download/$fileName',
          byteLength: bytes.length,
        );
      }
    }

    final fallbackFile = File('${Directory.systemTemp.path}/$fileName');
    fallbackFile.writeAsBytesSync(bytes, flush: true);
    return RecapPdfSaveResult(
      fileName: fileName,
      contentUri: fallbackFile.uri.toString(),
      cachePath: fallbackFile.path,
      displayLocation: fallbackFile.path,
      byteLength: bytes.length,
    );
  }

  static Future<bool> openPdf(RecapPdfSaveResult file) async {
    if (!Platform.isAndroid) return false;
    final opened = await _channel.invokeMethod<bool>('openPdf', {
      'contentUri': file.contentUri,
      'cachePath': file.cachePath,
    });
    return opened ?? false;
  }

  static Future<bool> sharePdf(RecapPdfSaveResult file) async {
    if (!Platform.isAndroid) return false;
    final shared = await _channel.invokeMethod<bool>('sharePdf', {
      'contentUri': file.contentUri,
      'cachePath': file.cachePath,
      'fileName': file.fileName,
    });
    return shared ?? false;
  }
}
