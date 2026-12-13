import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/stored_image.dart';
import '../models/plant_summary.dart';
import '../monitoring_constants.dart';

/// Kartu Tanaman yang Sedang Dipantau (Group 11 pada Figma 27_Belum_Ada_Pemeriksaan)
///
/// Spesifikasi visual Figma:
/// - Ukuran: lebar 342px, tinggi 84px, radius 24px, latar #FFFFFF
/// - Bayangan: 0 4 14 rgba(0, 38, 0, 0.09)
/// - Foto tanaman: 60x60px, radius 16px di kiri (placeholder jika photoPath null)
/// - Label: 'TANAMAN YANG DIPANTAU', Inter 700, 10px, warna #8E8E8E
/// - Nama: e.g. 'Tomat Cherry Blok A', Inter 700, 15px, warna #000000
/// - Chevron icon: 18px warna #8E8E8E untuk memicu dropdown tepat di bawah kartu
/// - Badge: 'Aktif Pantau', lebar 81px, tinggi 22px, radius 11px, latar #C5F3C1, teks #178401
class MonitoredPlantCard extends StatelessWidget {
  final PlantSummary plant;
  final bool isDropdownOpen;
  final VoidCallback? onDropdownTap;

  const MonitoredPlantCard({
    super.key,
    required this.plant,
    this.isDropdownOpen = false,
    this.onDropdownTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MonitoringConstants.plantCardWidth,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onDropdownTap,
            borderRadius: BorderRadius.circular(
              MonitoringConstants.plantCardRadius,
            ),
            child: Container(
              width: double.infinity,
              height: MonitoringConstants.plantCardHeight,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.all(
                  Radius.circular(MonitoringConstants.plantCardRadius),
                ),
                boxShadow: MonitoringConstants.plantCardShadow,
              ),
              padding: const EdgeInsets.all(12.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Foto Tanaman (60x60px, radius 16px) dengan Fallback Placeholder
                  ClipRRect(
                    borderRadius: BorderRadius.circular(
                      MonitoringConstants.plantImageRadius,
                    ),
                    child: SizedBox(
                      width: MonitoringConstants.plantImageSize,
                      height: MonitoringConstants.plantImageSize,
                      child: plant.effectivePhotoPath != null
                          ? StoredImage(
                              path: plant.effectivePhotoPath!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _buildImageFallback(),
                            )
                          : _buildImageFallback(),
                    ),
                  ),

                  const SizedBox(width: 12.0),

                  // 2. Info Tanaman & Badge Aktif Pantau
                  Expanded(
                    child: SizedBox(
                      height: MonitoringConstants.plantImageSize,
                      child: Stack(
                        children: [
                          // Label & Nama Tanaman (diberi batas kanan aman agar tidak tertimpa chip atau panah)
                          Positioned(
                            left: 0,
                            top: 0,
                            bottom: 0,
                            right: 88.0,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'TANAMAN YANG DIPANTAU',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 10.0,
                                    fontWeight: FontWeight.w700,
                                    height: 12.0 / 10.0,
                                    color: MonitoringConstants.plantLabelColor,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                                const SizedBox(height: 4.0),
                                Text(
                                  plant.name,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 15.0,
                                    fontWeight: FontWeight.w700,
                                    height: 18.0 / 15.0,
                                    color: Color(0xFF000000),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),

                          // Ikon Panah Dropdown di tengah vertikal kartu (bukan menempel di pojok atas)
                          Positioned(
                            right: 0,
                            top: 0,
                            bottom: 22.0,
                            width: 81.0,
                            child: Center(
                              child: AnimatedRotation(
                                turns: isDropdownOpen ? 0.5 : 0.0,
                                duration: const Duration(milliseconds: 200),
                                child: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20.0,
                                  color: MonitoringConstants.plantLabelColor,
                                ),
                              ),
                            ),
                          ),

                          // Badge "Aktif Pantau" di Pojok Kanan Bawah (Sesuai Figma)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 81.0,
                              height: 22.0,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: MonitoringConstants.activeBadgeBg,
                                borderRadius: BorderRadius.all(Radius.circular(11.0)),
                              ),
                              child: const Text(
                                'Aktif Pantau',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 10.0,
                                  fontWeight: FontWeight.w700,
                                  height: 12.0 / 10.0,
                                  color: MonitoringConstants.activeBadgeText,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Placeholder foto tanaman jika Anggota 1 belum menyediakan foto lokal
  Widget _buildImageFallback() {
    return Container(
      color: AppColors.primaryGreenSoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_rounded,
        color: MonitoringConstants.primaryActionGreen,
        size: 28.0,
      ),
    );
  }
}

/// Menu Dropdown Terbuka Tepat di Bawah Kartu Tanaman
/// Menampilkan daftar tanaman terdaftar, jumlah pemeriksaan, dan menandai tanaman aktif.
class MonitoredPlantDropdownMenu extends StatelessWidget {
  final List<PlantSummary> plants;
  final PlantSummary selectedPlant;
  final ValueChanged<PlantSummary> onPlantSelected;

  const MonitoredPlantDropdownMenu({
    super.key,
    required this.plants,
    required this.selectedPlant,
    required this.onPlantSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MonitoringConstants.plantCardWidth,
        ),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(
              color: MonitoringConstants.emptyCardBorder,
              width: 1.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 38, 0, 0.16),
                offset: Offset(0, 8),
                blurRadius: 20,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Text(
                  'PILIH TANAMAN LAIN',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10.0,
                    fontWeight: FontWeight.w700,
                    color: MonitoringConstants.plantLabelColor,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const Divider(height: 1),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: plants.map((p) {
                      final isSelected = p.id == selectedPlant.id;

                      return InkWell(
                        onTap: () => onPlantSelected(p),
                        child: Container(
                          color: isSelected
                              ? AppColors.primaryGreenSoft.withValues(alpha: 0.35)
                              : Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 10.0,
                          ),
                          child: Row(
                            children: [
                              // Thumbnail atau Placeholder
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8.0),
                                child: SizedBox(
                                  width: 36.0,
                                  height: 36.0,
                                  child: p.effectivePhotoPath != null
                                      ? StoredImage(
                                          path: p.effectivePhotoPath!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _buildThumbFallback(),
                                        )
                                      : _buildThumbFallback(),
                                ),
                              ),
                              const SizedBox(width: 12.0),

                              // Nama Tanaman & Keterangan Pemeriksaan
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.name,
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13.5,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: isSelected
                                            ? MonitoringConstants.primaryActionGreen
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2.0),
                                    Text(
                                      '${p.scanCount} pemeriksaan tersimpan',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 11.0,
                                        fontWeight: FontWeight.w400,
                                        color: p.scanCount > 0
                                            ? MonitoringConstants.primaryActionGreen
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // Checkmark jika terpilih
                              if (isSelected)
                                const Icon(
                                  Icons.check_circle_rounded,
                                  color: MonitoringConstants.primaryActionGreen,
                                  size: 20.0,
                                ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildThumbFallback() {
    return Container(
      color: AppColors.primaryGreenSoft,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_rounded,
        color: MonitoringConstants.primaryActionGreen,
        size: 18.0,
      ),
    );
  }
}
