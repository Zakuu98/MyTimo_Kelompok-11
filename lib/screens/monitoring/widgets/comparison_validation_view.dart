import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../models/comparison_models.dart';
import '../monitoring_constants.dart';
import 'monitoring_date_helper.dart';

/// Kartu tampilan validasi/status non-ready pada Halaman 29_Perbandingan.
///
/// Menggantikan kartu foto, kartu analisis perubahan kondisi, dan tombol simpan
/// saat [ComparisonStatus] bernilai `notEnoughData`, `notSamePlant`, atau `missingDiagnosis`.
class ComparisonValidationView extends StatelessWidget {
  final ComparisonStatus status;
  final String plantName;
  final bool hasZeroHistory;
  final DateTime? missingDiagnosisDate;
  final VoidCallback? onActionPressed;

  const ComparisonValidationView({
    super.key,
    required this.status,
    required this.plantName,
    this.hasZeroHistory = false,
    this.missingDiagnosisDate,
    this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    final config = _resolveConfig();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.p24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        border: Border.all(
          color: MonitoringConstants.emptyCardBorder,
          width: 1.0,
        ),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ikon info hijau
          Container(
            width: 56.0,
            height: 56.0,
            decoration: const BoxDecoration(
              color: MonitoringConstants.activeBadgeBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              size: 30.0,
              color: MonitoringConstants.primaryActionGreen,
            ),
          ),

          const SizedBox(height: AppSizes.p16),

          // Judul Validasi
          Text(
            config.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: MonitoringConstants.emptyTitleColor,
            ),
          ),

          const SizedBox(height: AppSizes.p8),

          // Penjelasan Validasi
          Text(
            config.message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.0,
              height: 1.45,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: AppSizes.p20),

          // Tombol Aksi
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onActionPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: MonitoringConstants.primaryActionGreen,
                foregroundColor: AppColors.textWhite,
                minimumSize: const Size(double.infinity, MonitoringConstants.actionButtonHeight),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(MonitoringConstants.comparisonActionRadius),
                ),
                elevation: 0,
              ),
              child: Text(
                config.actionLabel,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  _ValidationConfig _resolveConfig() {
    switch (status) {
      case ComparisonStatus.notEnoughData:
        final firstSentence = hasZeroHistory
            ? 'Tanaman ini belum memiliki riwayat pemeriksaan.'
            : 'Tanaman ini baru memiliki satu riwayat pemeriksaan.';
        return _ValidationConfig(
          title: 'Belum cukup data',
          message:
              '$firstSentence Lakukan pemeriksaan kembali untuk membandingkan perkembangan kondisi tanaman.',
          actionLabel: 'Lakukan Pemeriksaan',
        );

      case ComparisonStatus.notSamePlant:
        final safePlantName = plantName.trim().isNotEmpty ? plantName : 'tanaman ini';
        return _ValidationConfig(
          title: 'Belum bisa dibandingkan',
          message:
              'Pemeriksaan yang dipilih berasal dari tanaman berbeda. Pilih dua pemeriksaan dari $safePlantName.',
          actionLabel: 'Pilih Ulang Pemeriksaan',
        );

      case ComparisonStatus.missingDiagnosis:
        final dateLabel = missingDiagnosisDate != null
            ? MonitoringDateHelper.formatShortDate(missingDiagnosisDate!)
            : 'terpilih';
        return _ValidationConfig(
          title: 'Diagnosis belum tersedia',
          message:
              'Pemeriksaan $dateLabel belum memiliki hasil diagnosis, jadi belum bisa dibandingkan. Selesaikan diagnosis terlebih dahulu.',
          actionLabel: 'Lihat Pemeriksaan',
        );

      case ComparisonStatus.sameExam:
      case ComparisonStatus.ready:
        return const _ValidationConfig(
          title: 'Belum bisa dibandingkan',
          message: 'Pilih dua pemeriksaan yang berbeda untuk dibandingkan.',
          actionLabel: 'Pilih Ulang Pemeriksaan',
        );
    }
  }
}

class _ValidationConfig {
  final String title;
  final String message;
  final String actionLabel;

  const _ValidationConfig({
    required this.title,
    required this.message,
    required this.actionLabel,
  });
}
