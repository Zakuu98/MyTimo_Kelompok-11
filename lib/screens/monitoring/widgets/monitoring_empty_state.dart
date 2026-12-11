import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../monitoring_constants.dart';
import 'plant_pot_empty_illustration.dart';

/// Komponen Konten Tengah untuk kondisi "27_Belum_Ada_Tanaman"
///
/// Karakteristik Layout & Tipografi:
/// - Lebar maksimal: 324px (rata tengah)
/// - Menggunakan teks deskripsi dengan auto-wrap (tanpa \n manual)
/// - Tombol "+ Tambah Tanaman Baru" berbentuk pil (StadiumBorder)
class MonitoringEmptyState extends StatelessWidget {
  final VoidCallback onAddPlant;

  const MonitoringEmptyState({
    super.key,
    required this.onAddPlant,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MonitoringConstants.emptyContainerMaxWidth,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Ilustrasi Pot Tanaman
              const PlantPotEmptyIllustration(
                width: 90.0,
                height: 90.0,
              ),

              const SizedBox(height: AppSizes.p20),

              // 2. Judul Empty State
              const Text(
                'Belum Ada Data Tanaman',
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

              // 3. Deskripsi Pendukung (Auto-wrap tanpa '\n' manual)
              const Text(
                'Tambahkan tanaman tomat pertama Anda untuk memulai pemantauan kesehatan dan riwayat pemindaian.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w400,
                  height: 15.0 / 12.0,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: AppSizes.p24),

              // 4. Tombol Utama "+ Tambah Tanaman Baru"
              SizedBox(
                width: MonitoringConstants.addPlantButtonWidth,
                height: MonitoringConstants.addPlantButtonHeight,
                child: ElevatedButton(
                  onPressed: onAddPlant,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: MonitoringConstants.primaryActionGreen,
                    foregroundColor: AppColors.textWhite,
                    elevation: 0,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
                  ),
                  child: const Text(
                    '+ Tambah Tanaman Baru',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: MonitoringConstants.addPlantButtonFontSize,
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
