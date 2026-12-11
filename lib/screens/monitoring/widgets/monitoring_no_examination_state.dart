import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../monitoring_constants.dart';

/// Konten Empty State untuk kondisi "27_Belum_Ada_Pemeriksaan"
///
/// Spesifikasi Visual (Figma CSS canvas 390x844):
/// - Kontainer kartu putih: lebar 342px, radius 24px, border #E5E7EB
/// - Logo scan kotak: 68x68px, radius 20px, gradien horizontal #DF4B2C -> #E89746,
///   bayangan 0 6 14 rgba(0, 38, 0, 0.3), ikon scan putih 36px
/// - Judul: 'Belum ada pemeriksaan', Inter 700, 16px, #111827
/// - Deskripsi: '[Nama Tanaman] belum pernah dipindai. Lakukan pemindaian dan simpan hasil diagnosis untuk mulai memantau perkembangan.'
///   Inter 400, 12px, #6B7280 (Auto-wrap tanpa '\n')
/// - Tombol: 'Pindai Tanaman', lebar 214px, tinggi 46px, radius pil, hijau #2D7A42
class MonitoringNoExaminationState extends StatelessWidget {
  final String plantName;
  final VoidCallback onScanPressed;

  const MonitoringNoExaminationState({
    super.key,
    required this.plantName,
    required this.onScanPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MonitoringConstants.emptyCardWidth,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(
              MonitoringConstants.emptyCardRadius,
            ),
            border: Border.all(
              color: MonitoringConstants.emptyCardBorder,
              width: 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.p24,
            vertical: AppSizes.p32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Logo Kotak Scan (68x68px)
              Container(
                width: MonitoringConstants.scanLogoBoxSize,
                height: MonitoringConstants.scanLogoBoxSize,
                decoration: const BoxDecoration(
                  gradient: MonitoringConstants.scanBoxGradient,
                  borderRadius: BorderRadius.all(
                    Radius.circular(MonitoringConstants.scanLogoBoxRadius),
                  ),
                  boxShadow: MonitoringConstants.scanLogoShadow,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.crop_free_rounded,
                  size: MonitoringConstants.scanLogoIconSize,
                  color: AppColors.textWhite,
                ),
              ),

              const SizedBox(height: AppSizes.p20),

              // 2. Judul Empty State
              const Text(
                'Belum ada pemeriksaan',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16.0,
                  fontWeight: FontWeight.w700,
                  height: 19.0 / 16.0,
                  color: MonitoringConstants.emptyTitleColor,
                ),
              ),

              const SizedBox(height: AppSizes.p8),

              // 3. Deskripsi Dinamis (Nama Tanaman + Auto-wrap)
              Text(
                '$plantName belum pernah dipindai. Lakukan pemindaian dan simpan hasil diagnosis untuk mulai memantau perkembangan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w400,
                  height: 15.0 / 12.0,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: AppSizes.p24),

              // 4. Tombol Utama "Pindai Tanaman"
              SizedBox(
                width: MonitoringConstants.actionButtonWidth,
                height: MonitoringConstants.actionButtonHeight,
                child: ElevatedButton(
                  onPressed: onScanPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MonitoringConstants.primaryActionGreen,
                    foregroundColor: AppColors.textWhite,
                    elevation: 0,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.p16,
                    ),
                  ),
                  child: const Text(
                    'Pindai Tanaman',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: MonitoringConstants.actionButtonFontSize,
                      fontWeight: FontWeight.w700,
                      height: 16.0 / 13.5,
                      color: AppColors.textWhite,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
