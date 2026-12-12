import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../theme/app_colors.dart';
import '../../profile/profile_screen.dart';
import '../../scan/camera_scan_screen.dart';
import '../../treatment/treatment_plan_screen.dart';

/// Header bagian atas Home sesuai Desain Figma Frame: home
/// Berisi Avatar, Greeting ("Selamat Datang," / "Pak Joko Santoso"), Bell Notifikasi, dan Search Bar
class HomeHeaderCard extends StatelessWidget {
  final TextEditingController? searchController;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onNotificationTap;

  const HomeHeaderCard({
    super.key,
    this.searchController,
    this.onSearchChanged,
    this.onNotificationTap,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        final user = auth.currentUser;
        final displayName = (user != null && user.name.trim().isNotEmpty)
            ? user.name.trim()
            : 'Pak Joko Santoso';

        final topInset = MediaQuery.of(context).padding.top;
        final headerContentHeight = topInset + 116;
        final totalHeaderHeight = headerContentHeight + 24;

        return SizedBox(
          height: totalHeaderHeight,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Background Gradient Hijau (ukuran sama dengan halaman Riwayat)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: headerContentHeight,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.homeHeaderGradientFigma,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 24,
                          right: 24,
                          top: 22,
                        ),
                        child: Row(
                          children: [
                            // Avatar (46x46)
                            GestureDetector(
                              key: const Key('home_avatar_button'),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const ProfileScreen(),
                                  ),
                                );
                              },
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.homeHeaderAvatarBg,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.homeHeaderAvatarBorder,
                                    width: 1.0,
                                  ),
                                ),
                                child: (user != null &&
                                        user.avatarPath.startsWith('assets/') &&
                                        user.avatarPath !=
                                            'assets/images/farmer_avatar.webp')
                                    ? ClipOval(
                                        child: Image.asset(
                                          user.avatarPath,
                                          width: 46,
                                          height: 46,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  const Icon(
                                            Icons.person_rounded,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        ),
                                      )
                                    : Center(
                                        child: Image.asset(
                                          'assets/custom_assets/icons/ic_user.png',
                                          width: 24,
                                          height: 24,
                                          color: Colors.white,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  const Icon(
                                            Icons.person_rounded,
                                            color: Colors.white,
                                            size: 24,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Greeting & Name
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text(
                                    'Selamat Datang,',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 12.0,
                                      fontWeight: FontWeight.w400,
                                      color: Color(0xE6FFFFFF),
                                      height: 1.25,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Poppins',
                                      fontSize: 18.0,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Bell Notification with Red Badge (46x46)
                            GestureDetector(
                              onTap: onNotificationTap ??
                                  () => _showNotificationSheet(context),
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.homeHeaderAvatarBg,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: AppColors.homeHeaderAvatarBorder,
                                    width: 1.0,
                                  ),
                                ),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Center(
                                      child: Image.asset(
                                        'assets/custom_assets/icons/ic_bell.png',
                                        width: 22,
                                        height: 22,
                                        color: Colors.white,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                const Icon(
                                          Icons.notifications_none_rounded,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                    // Red indicator dot with white border
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: AppColors.homeNotificationDot,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: Colors.white,
                                            width: 1.5,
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
              ),

              // Search Bar Floating (posisi sama dengan halaman Riwayat)
              Positioned(
                bottom: 0,
                left: 24,
                right: 24,
                height: 48,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F002600),
                        blurRadius: 10,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.search_rounded,
                        color: AppColors.homeSearchIcon,
                        size: 22,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: searchController,
                          onChanged: onSearchChanged,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.0,
                            color: Colors.black87,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            contentPadding: EdgeInsets.zero,
                            hintText: 'Cari tanaman, penyakit, atau catatan…',
                            hintStyle: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.0,
                              fontWeight: FontWeight.w400,
                              color: AppColors.homeSearchText,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showNotificationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Pusat Notifikasi',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111827),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Ketuk notifikasi untuk langsung menuju halaman terkait',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 14),
                _buildNotifTile(
                  icon: Icons.history_rounded,
                  iconColor: const Color(0xFF178401),
                  iconBg: const Color(0xFFEAF9E7),
                  title: 'Riwayat Scan Tersimpan',
                  subtitle: 'Tomat Cherry Blok A • Ketuk untuk lihat riwayat',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    try {
                      context.read<NavigationProvider>().setIndex(3);
                    } catch (_) {}
                  },
                ),
                const SizedBox(height: 8),
                _buildNotifTile(
                  icon: Icons.medical_services_outlined,
                  iconColor: const Color(0xFFBA6900),
                  iconBg: const Color(0xFFFEF3C7),
                  title: 'Pengingat Penanganan Aktif',
                  subtitle: 'Cek jadwal penyemprotan & progres rawat',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TreatmentPlanScreen(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _buildNotifTile(
                  icon: Icons.camera_alt_outlined,
                  iconColor: const Color(0xFFD91C1C),
                  iconBg: const Color(0xFFFEE2E2),
                  title: 'Waktunya Pemeriksaan Berkala',
                  subtitle: 'Pindai daun tomat untuk memantau perkembangan',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const CameraScanScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNotifTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFFF9FAFB),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: iconBg,
                child: Icon(icon, color: iconColor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9CA3AF),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
