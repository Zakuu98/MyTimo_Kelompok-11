import 'package:flutter/material.dart';
import '../monitoring_constants.dart';

/// Widget reusable kartu fitur pada bagian "Fitur Analisis & Pemantauan".
///
/// Mendukung 2 varian:
/// 1. Varian Aktif ([isLocked] = false): Tampilan putih bersih, ikon hijau cerah,
///    teks aksi dan panah kanan. Menjalankan [onTap].
/// 2. Varian Terkunci ([isLocked] = true): Tampilan putih transparan (opacity 0.7),
///    ikon gembok kecil di badge/subtitle, tanpa panah, dan menjalankan [onLockedTap]
///    untuk memunculkan dialog edukasi pengguna.
class FeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionText;
  final IconData icon;
  final bool isLocked;
  final VoidCallback? onTap;
  final VoidCallback? onLockedTap;

  const FeatureCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionText,
    required this.icon,
    this.isLocked = false,
    this.onTap,
    this.onLockedTap,
  });

  @override
  Widget build(BuildContext context) {
    // Opacity dan warna berbeda saat varian terkunci
    final cardBgColor = isLocked
        ? const Color.fromRGBO(255, 255, 255, 0.70)
        : Colors.white;

    final titleColor = isLocked
        ? const Color.fromRGBO(0, 0, 0, 0.70)
        : Colors.black;

    final subtitleColor = isLocked
        ? const Color.fromRGBO(142, 142, 142, 0.70)
        : const Color(0xFF8E8E8E);

    final iconBgGradient = isLocked
        ? MonitoringConstants.featureIconBgGradientLocked
        : MonitoringConstants.featureIconBgGradient;

    final iconColor = isLocked
        ? const Color.fromRGBO(23, 132, 1, 0.70)
        : MonitoringConstants.navActiveMonitor;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(MonitoringConstants.featureCardRadius),
      child: InkWell(
        onTap: isLocked ? onLockedTap : onTap,
        borderRadius: BorderRadius.circular(MonitoringConstants.featureCardRadius),
        child: Container(
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(MonitoringConstants.featureCardRadius),
            boxShadow: MonitoringConstants.featureCardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Ikon Fitur (Kotak gradient 40x40 dengan border putih)
              Container(
                width: 40.0,
                height: 40.0,
                decoration: BoxDecoration(
                  gradient: iconBgGradient,
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(color: Colors.white, width: 2.0),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 20.0,
                    color: iconColor,
                  ),
                ),
              ),

              const SizedBox(height: 8.0),

              // 2. Judul dan Subjudul Fitur
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  if (isLocked)
                    // Varian Terkunci: Ikon gembok kecil tepat di samping teks "Butuh 2 pemeriksaan"
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_rounded,
                          size: 12.0,
                          color: subtitleColor,
                        ),
                        const SizedBox(width: 4.0),
                        Flexible(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11.0,
                              fontWeight: FontWeight.w400,
                              color: subtitleColor,
                            ),
                          ),
                        ),
                      ],
                    )
                  else
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.0,
                        fontWeight: FontWeight.w400,
                        color: subtitleColor,
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 4.0),

              // 3. Baris Aksi Bawah (Hanya untuk Varian Aktif, Varian Terkunci tidak ada baris "Terkunci")
              if (!isLocked)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        actionText ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.0,
                          fontWeight: FontWeight.w700,
                          color: MonitoringConstants.navActiveMonitor,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 14.0,
                      color: MonitoringConstants.navActiveMonitor,
                    ),
                  ],
                )
              else
                // Penjaga keselarasan tinggi vertikal dengan kartu aktif di sebelahnya
                const SizedBox(height: 14.0),
            ],
          ),
        ),
      ),
    );
  }
}
