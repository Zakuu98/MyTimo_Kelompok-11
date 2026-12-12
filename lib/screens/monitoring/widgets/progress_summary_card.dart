import 'package:flutter/material.dart';
import '../models/progress_trend.dart';
import '../monitoring_constants.dart';

/// Kartu ringkasan perkembangan tanaman (Frame 27_Baru_1_Pemeriksaan & Frame 27_Monitoring_Tanaman)
///
/// Menampilkan status ringkas kondisi kesehatan tanaman terpilih.
/// Mendukung:
/// 1. Kondisi 3 (Baru 1 pemeriksaan): Tanpa data pembanding, judul default "Baru 1 pemeriksaan".
/// 2. Kondisi 4 (Multiple diagnosis): Menggunakan factory [ProgressSummaryCard.multipleDiagnosis]
///    untuk memetakan status tren [ProgressTrend] (Membaik, Memburuk, Tetap) beserta variasi gradien visual.
///
/// Sesuai koreksi pengguna:
/// - TIDAK menampilkan progress bar putih (tidak bermakna/tidak memiliki dasar data).
/// - TIDAK menampilkan kalimat spekulatif seperti "Gejala bercak berkurang 45%".
class ProgressSummaryCard extends StatelessWidget {
  final String? diseaseName;
  final String title;
  final String? subtitle;
  final String label;
  final ProgressTrend? trend;
  final LinearGradient? customGradient;

  const ProgressSummaryCard({
    super.key,
    this.diseaseName,
    this.title = 'Baru 1 pemeriksaan',
    this.subtitle,
    this.label = 'RINGKASAN PERKEMBANGAN',
    this.trend,
    this.customGradient,
  });

  /// Factory khusus untuk Kondisi 4 (Multiple Diagnosis, >= 2 pemeriksaan)
  factory ProgressSummaryCard.multipleDiagnosis({
    Key? key,
    required ProgressTrend trend,
    required int examCount,
    required String latestDiseaseName,
    required String previousDiseaseName,
  }) {
    final title = trend.statusTitle;
    final subtitle =
        '$examCount pemeriksaan • Terakhir: $latestDiseaseName, sebelumnya: $previousDiseaseName';

    LinearGradient gradient;
    switch (trend) {
      case ProgressTrend.improved:
        gradient = MonitoringConstants.statusCardGradientImproved;
        break;
      case ProgressTrend.worsened:
        gradient = MonitoringConstants.statusCardGradientWorsened;
        break;
      case ProgressTrend.same:
        gradient = MonitoringConstants.statusCardGradientSame;
        break;
    }

    return ProgressSummaryCard(
      key: key,
      label: 'STATUS PERKEMBANGAN',
      title: title,
      subtitle: subtitle,
      trend: trend,
      customGradient: gradient,
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradient = customGradient ?? MonitoringConstants.statusCardGradient;
    final effectiveSubtitle =
        subtitle ?? 'Kondisi terakhir: ${diseaseName ?? '-'} - belum ada pembanding';

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 112.0),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(MonitoringConstants.statusCardRadius),
        boxShadow: MonitoringConstants.statusCardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Elemen dekoratif lingkaran putih blur di latar belakang
          Positioned(
            right: -30.0,
            top: -20.0,
            child: Container(
              width: 150.0,
              height: 150.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),

          // Konten Teks Kartu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Label Kategori Status
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 6.0),

                // Judul Utama Status
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6.0),

                // Deskripsi Dinamis
                Text(
                  effectiveSubtitle,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.0,
                    fontWeight: FontWeight.w400,
                    height: 1.33,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
