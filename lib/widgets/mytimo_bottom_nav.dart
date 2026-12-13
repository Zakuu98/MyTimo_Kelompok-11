import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/navigation_provider.dart';
import '../screens/main_navigation_screen.dart';
import '../services/scan_access_helper.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

class MyTimoBottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int>? onTabSelected;
  final VoidCallback? onPindaiTap;

  const MyTimoBottomNav({
    super.key,
    this.activeIndex = 0,
    this.onTabSelected,
    this.onPindaiTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return SizedBox(
      height: 94 + (bottomInset > 0 ? bottomInset - 10 : 0),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 68 + bottomInset,
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 12,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Row(
              children: [
                Expanded(
                  child: _buildNavTab(
                    label: 'Beranda',
                    iconAsset: 'assets/custom_assets/icons/ic_home.png',
                    fallbackIcon: Icons.home_rounded,
                    isActive: activeIndex == 0,
                    onTap: () => _handleTabTap(context, 0),
                  ),
                ),
                Expanded(
                  child: _buildNavTab(
                    label: 'Tanaman',
                    iconAsset: 'assets/custom_assets/icons/ic_sprout.png',
                    fallbackIcon: Icons.eco_outlined,
                    isActive: activeIndex == 1,
                    onTap: () => _handleTabTap(context, 1),
                  ),
                ),
                const SizedBox(width: 76),
                Expanded(
                  child: _buildNavTab(
                    label: 'Riwayat',
                    iconAsset: 'assets/custom_assets/icons/ic_clock.png',
                    fallbackIcon: Icons.history_rounded,
                    isActive: activeIndex == 3,
                    onTap: () => _handleTabTap(context, 3),
                  ),
                ),
                Expanded(
                  child: _buildNavTab(
                    label: 'Monitor',
                    iconAsset: 'assets/custom_assets/icons/ic_activity.png',
                    fallbackIcon: Icons.show_chart_rounded,
                    isActive: activeIndex == 4,
                    onTap: () => _handleTabTap(context, 4),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: 0,
            child: GestureDetector(
              onTap: onPindaiTap ?? () {
                final navigator = Navigator.of(context);
                if (activeIndex == 2 &&
                    MainNavigationScreen.isMounted &&
                    navigator.canPop()) {
                  try {
                    Provider.of<NavigationProvider>(context, listen: false).setIndex(0);
                  } catch (_) {}
                  navigator.popUntil(
                    (route) => route.settings.name == '/home' || route.isFirst,
                  );
                  openScannerSheet(navigator.context);
                  return;
                }
                openScannerSheet(context);
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 66,
                    height: 66,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 52,
                        height: 52,
                        decoration: const BoxDecoration(
                          gradient: AppColors.homeFabGradient,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.crop_free_rounded,
                            color: Colors.white,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Pindai',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.homeFabScanText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _handleTabTap(BuildContext context, int index) {
    if (onTabSelected != null) {
      onTabSelected!(index);
      return;
    }

    try {
      Provider.of<NavigationProvider>(context, listen: false).setIndex(index);
    } catch (_) {}

    if (MainNavigationScreen.isMounted && Navigator.of(context).canPop()) {
      Navigator.of(context).popUntil(
        (route) => route.settings.name == '/home' || route.isFirst,
      );
    } else if (!MainNavigationScreen.isMounted) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          settings: const RouteSettings(name: '/home'),
          builder: (_) => const MainNavigationScreen(),
        ),
        (route) => false,
      );
    }
  }

  Widget _buildNavTab({
    required String label,
    required String iconAsset,
    required IconData fallbackIcon,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final color = isActive ? AppColors.homeNavActive : AppColors.homeNavInactive;

    return InkWell(
      onTap: onTap,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            iconAsset,
            width: 24,
            height: 24,
            color: color,
            errorBuilder: (context, error, stackTrace) => Icon(
              fallbackIcon,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> openScannerSheet(BuildContext context) async {
    if (!await ScanAccessHelper.ensurePlantRegistered(context)) return;
    if (!context.mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppSizes.radius2XL)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.p24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.divider,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.p20),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFFFE3E0),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.crop_free_rounded,
                        color: AppColors.homeBannerBtnText,
                      ),
                    ),
                    const SizedBox(width: AppSizes.p12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pemindaian Daun Tomat',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Diagnosis Penyakit AI On-Device Offline',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSizes.p20),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEAF9E7),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: AppColors.primaryGreen,
                    ),
                  ),
                  title: const Text(
                    'Buka Kamera dengan Framing Guide',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Arahkan ke daun tomat bergejala (2 detik)',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    ScanAccessHelper.launchCameraScan(context);
                  },
                ),
                const SizedBox(height: AppSizes.p8),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFEFF6FF),
                    child: Icon(
                      Icons.photo_library_rounded,
                      color: Color(0xFF2563EB),
                    ),
                  ),
                  title: const Text(
                    'Pilih Foto dari Galeri',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Analisis foto daun yang tersimpan di HP',
                    style: TextStyle(fontFamily: 'Inter', fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    ScanAccessHelper.launchGalleryScan(context);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
