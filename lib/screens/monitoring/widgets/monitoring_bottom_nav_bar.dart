import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../monitoring_constants.dart';

/// Bottom Navigation Bar khusus Modul 4 sesuai spesifikasi Figma (Frame 27_Belum_Ada_Tanaman)
///
/// Memakai token tema AppColors, AppSizes, dan MonitoringConstants.
class MonitoringBottomNavBar extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onScanPressed;

  const MonitoringBottomNavBar({
    super.key,
    this.activeIndex = 4, // Default: Tab 'Monitor' (index 4) aktif
    this.onTabSelected,
    this.onScanPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 98.0, // Memberikan ruang ekstra untuk tonjolan tombol Pindai
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // 1. Bar Utama (Tinggi 80px)
          Container(
            height: MonitoringConstants.bottomNavHeight,
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(MonitoringConstants.bottomNavRadius),
                topRight: Radius.circular(MonitoringConstants.bottomNavRadius),
              ),
              boxShadow: MonitoringConstants.bottomNavShadow,
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Tab 0: Beranda
                  Expanded(
                    child: _buildNavItem(
                      index: 0,
                      label: 'Beranda',
                      icon: Icons.home_outlined,
                      isActive: activeIndex == 0,
                    ),
                  ),

                  // Tab 1: Tanaman
                  Expanded(
                    child: _buildNavItem(
                      index: 1,
                      label: 'Tanaman',
                      icon: Icons.eco_outlined,
                      isActive: activeIndex == 1,
                    ),
                  ),

                  // Slot kosong di tengah untuk Tombol Pindai yang menonjol
                  const Expanded(
                    child: SizedBox(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(bottom: AppSizes.p8),
                            child: Text(
                              'Pindai',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.0,
                                fontWeight: FontWeight.w700,
                                height: 13.0 / 11.0,
                                color: MonitoringConstants.navScanLabel,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Tab 3: Riwayat
                  Expanded(
                    child: _buildNavItem(
                      index: 3,
                      label: 'Riwayat',
                      icon: Icons.access_time_rounded,
                      isActive: activeIndex == 3,
                    ),
                  ),

                  // Tab 4: Monitor (Aktif)
                  Expanded(
                    child: _buildNavItem(
                      index: 4,
                      label: 'Monitor',
                      icon: Icons.trending_up_rounded,
                      isActive: activeIndex == 4,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 2. Tombol Pindai Menonjol di Tengah (Floating Action Scan Ring)
          Positioned(
            top: 0.0, // Menonjol ke atas dari bar utama
            child: GestureDetector(
              onTap: onScanPressed ??
                  () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Membuka Kamera Pemindaian AI (Modul Pindai)...'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
              child: Container(
                width: MonitoringConstants.scanRingOuterSize,
                height: MonitoringConstants.scanRingOuterSize,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  boxShadow: MonitoringConstants.scanButtonShadow,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: MonitoringConstants.scanRingInnerSize,
                  height: MonitoringConstants.scanRingInnerSize,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: MonitoringConstants.scanButtonGradient,
                  ),
                  child: const Icon(
                    Icons.crop_free_rounded,
                    size: MonitoringConstants.scanIconSize,
                    color: AppColors.textWhite,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required bool isActive,
  }) {
    final color = isActive
        ? MonitoringConstants.navActiveMonitor
        : MonitoringConstants.navInactive;

    return InkWell(
      onTap: () {
        if (onTabSelected != null) {
          onTabSelected!(index);
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: MonitoringConstants.bellIconSize,
            color: color,
          ),
          const SizedBox(height: AppSizes.p4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.0,
              fontWeight: FontWeight.w700,
              height: 13.0 / 11.0,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
