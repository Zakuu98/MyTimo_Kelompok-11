import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../monitoring_constants.dart';

/// Reusable Sub-Header Widget untuk sub-halaman Modul 4
/// (Digunakan pada Halaman 28_Timeline_Kondisi, Halaman 29_Perbandingan, dll).
///
/// Memiliki tombol panah kembali ([onBackTap] atau [Navigator.pop]) dan judul halaman.
/// Menggunakan gradien, radius, dan shadow yang konsisten dengan [MonitoringConstants].
class MonitoringSubHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onBackTap;

  const MonitoringSubHeader({
    super.key,
    required this.title,
    this.onBackTap,
  });

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: MonitoringConstants.headerGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(MonitoringConstants.headerRadius),
          bottomRight: Radius.circular(MonitoringConstants.headerRadius),
        ),
        boxShadow: MonitoringConstants.headerShadow,
      ),
      padding: EdgeInsets.only(
        top: topPadding + AppSizes.p14,
        bottom: AppSizes.p20,
        left: AppSizes.p16,
        right: AppSizes.p24,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Tombol Kembali
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(20.0),
            child: InkWell(
              onTap: onBackTap ?? () => Navigator.maybePop(context),
              borderRadius: BorderRadius.circular(20.0),
              child: const Padding(
                padding: EdgeInsets.all(8.0),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 22.0,
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ),

          const SizedBox(width: 8.0),

          // Judul Halaman
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                height: 24.0 / 16.0,
                color: AppColors.textWhite,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
