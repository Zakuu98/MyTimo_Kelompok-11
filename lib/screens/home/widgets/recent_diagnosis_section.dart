import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/disease_model.dart';
import '../../../models/scan_history_model.dart';
import '../../../providers/dashboard_provider.dart';
import '../../../providers/navigation_provider.dart';
import '../../../providers/scan_history_provider.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../../../theme/app_text_styles.dart';

/// Bagian Pemeriksaan Terbaru sesuai Desain Figma Frame: home
/// Menampilkan kartu hasil deteksi visual (Tomat Cherry Blok A & Tomat Servo Bedeng 1)
/// serta mendukung navigasi detail penanganan penyakit (FR-05).
class RecentDiagnosisSection extends StatelessWidget {
  final VoidCallback? onSeeAll;

  const RecentDiagnosisSection({
    super.key,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    String searchQuery = '';
    try {
      searchQuery = context.watch<DashboardProvider>().searchQuery.toLowerCase();
    } catch (_) {}

    List<ScanHistoryItem> newlyAdded = const [];
    try {
      newlyAdded = context.watch<ScanHistoryProvider>().addedItems;
    } catch (_) {}

    final defaultCards = <({
      String imageAsset,
      String badgeText,
      Color badgeBg,
      Color badgeTextColor,
      String title,
      String subtitle,
      String diseaseId,
    })>[
      (
        imageAsset: 'assets/images/hero_tomatoes.webp',
        badgeText: 'Early Blight',
        badgeBg: AppColors.homeBadgeEarlyBlightBg,
        badgeTextColor: AppColors.homeBadgeEarlyBlightText,
        title: 'Tomat Cherry Blok A',
        subtitle: 'Hari ini • 94.2%',
        diseaseId: 'early_blight',
      ),
      (
        imageAsset: 'assets/custom_assets/images/jamur_septoria.png',
        badgeText: 'Septoria',
        badgeBg: AppColors.homeBadgeSeptoriaBg,
        badgeTextColor: AppColors.homeBadgeSeptoriaText,
        title: 'Tomat Servo Bedeng 1',
        subtitle: 'Kemarin • 88.0%',
        diseaseId: 'septoria',
      ),
      (
        imageAsset: 'assets/custom_assets/images/jamur_septoria.png',
        badgeText: 'Late Blight',
        badgeBg: AppColors.homeBadgeSeptoriaBg,
        badgeTextColor: AppColors.homeBadgeSeptoriaText,
        title: 'Tomat Mawar Bedeng 4',
        subtitle: '01 Okt • 89.5%',
        diseaseId: 'late_blight',
      ),
      (
        imageAsset: 'assets/images/hero_tomatoes.webp',
        badgeText: 'Sehat',
        badgeBg: AppColors.plantBadgeSehatBg,
        badgeTextColor: AppColors.plantBadgeSehatText,
        title: 'Tomat Sayur Blok C',
        subtitle: '20 Sep • 98.0%',
        diseaseId: 'early_blight',
      ),
    ];

    final dynamicCards = newlyAdded.map((item) {
      return (
        imageAsset: item.imageAsset,
        badgeText: item.diseaseName,
        badgeBg: item.badgeBgColor,
        badgeTextColor: item.badgeTextColor,
        title: item.plantName,
        subtitle: 'Baru saja • ${item.confidence.toStringAsFixed(1)}%',
        diseaseId: 'early_blight',
      );
    }).toList();

    final allCards = [...dynamicCards, ...defaultCards].where((c) {
      if (searchQuery.isEmpty) return true;
      return c.title.toLowerCase().contains(searchQuery) ||
          c.badgeText.toLowerCase().contains(searchQuery);
    }).take(4).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Pemeriksaan Terbaru',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF000000),
                ),
              ),
            ),
            GestureDetector(
              onTap: onSeeAll ??
                  () {
                    context.read<NavigationProvider>().setIndex(1);
                  },
              child: const Text(
                'Lihat Semua',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.homeSeeAllText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Horizontal Scroll Cards (maks 4 tanaman + tombol panah ke Daftar Tanaman)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              for (final card in allCards) ...[
                SizedBox(
                  width: 156,
                  child: _buildInspectionCard(
                    context,
                    imageAsset: card.imageAsset,
                    badgeText: card.badgeText,
                    badgeBg: card.badgeBg,
                    badgeTextColor: card.badgeTextColor,
                    title: card.title,
                    subtitle: card.subtitle,
                    diseaseId: card.diseaseId,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              if (allCards.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20, horizontal: 8),
                  child: Text(
                    'Tidak ada pemeriksaan yang cocok',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                ),

              // Tombol Panah menuju halaman Daftar Tanaman (tanpa kotak putih)
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onSeeAll ??
                      () {
                        context.read<NavigationProvider>().setIndex(1);
                      },
                  borderRadius: BorderRadius.circular(18),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 20,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEAF9E7),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Color(0xFF178401),
                            size: 20,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Lihat\nSemua',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF178401),
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInspectionCard(
    BuildContext context, {
    required String imageAsset,
    required String badgeText,
    required Color badgeBg,
    required Color badgeTextColor,
    required String title,
    required String subtitle,
    required String diseaseId,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openDiseaseDetails(context, diseaseId),
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 152,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [
              BoxShadow(
                color: Color(0x08002600),
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Image with Badge
                SizedBox(
                  height: 92,
                  width: double.infinity,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Image.asset(
                          imageAsset,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Container(
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.broken_image_rounded, color: Colors.grey),
                          ),
                        ),
                      ),
                      // Badge
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            badgeText,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10.0,
                              fontWeight: FontWeight.w700,
                              color: badgeTextColor,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Bottom Content
                Padding(
                  padding: const EdgeInsets.only(left: 10, top: 8, right: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.0,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF000000),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.0,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF8E8E8E),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openDiseaseDetails(BuildContext context, String diseaseId) {
    final dashboard = context.read<DashboardProvider>();
    final disease = dashboard.diseases.firstWhere(
      (d) =>
          d.id.toLowerCase() == diseaseId.toLowerCase() ||
          d.localName.toLowerCase().contains(diseaseId.toLowerCase()) ||
          d.scientificName.toLowerCase().contains(diseaseId.toLowerCase()),
      orElse: () => dashboard.diseases.isNotEmpty
          ? dashboard.diseases.first
          : const DiseaseModel(
              id: 'early_blight',
              localName: 'Early Blight (Alternaria)',
              scientificName: 'Alternaria solani',
              category: 'Jamur / Fungi',
              description:
                  'Bercak cincin konsentris coklat kehitaman pada daun bagian bawah tanaman tomat.',
              treatmentSteps: [
                'Pangkas daun yang terinfeksi dan buang jauh dari area kebun',
                'Semprotkan fungisida kontak berbahan aktif Mankozeb 2-3 g/L',
                'Atur jarak tanam agar sirkulasi udara lebih lancar',
              ],
              preventionSteps: [
                'Lakukan rotasi tanaman non-Solanaceae minimal 2 musim',
                'Gunakan mulsa plastik perak untuk menekan percikan air tanah',
                'Hindari penyiraman daun secara langsung (overhead watering)',
              ],
              imagePath: 'assets/images/hero_tomatoes.webp',
            ),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _DiseaseDetailSheet(disease: disease),
    );
  }
}

class _DiseaseDetailSheet extends StatelessWidget {
  final DiseaseModel disease;

  const _DiseaseDetailSheet({required this.disease});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radius2XL),
            ),
          ),
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.all(AppSizes.p24),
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
              const SizedBox(height: AppSizes.p16),

              // Title & Scientific Name
              Text(disease.localName, style: AppTextStyles.heading2),
              const SizedBox(height: AppSizes.p4),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.tomatoRedLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      disease.category,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.tomatoRed,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    disease.scientificName,
                    style: const TextStyle(
                      fontStyle: FontStyle.italic,
                      fontSize: 14.0,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.p12),

              // Description
              Text(disease.description, style: AppTextStyles.body),
              const SizedBox(height: AppSizes.p20),

              // Treatment Steps (FR-05)
              const Text('Langkah Penanganan (FR-05)', style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSizes.p8),
              ...disease.treatmentSteps.asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.p6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 10,
                        backgroundColor: AppColors.primaryGreen,
                        child: Text(
                          '${entry.key + 1}',
                          style: const TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: AppSizes.p10),
                      Expanded(child: Text(entry.value, style: AppTextStyles.body)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.p20),

              // Prevention Steps
              const Text('Langkah Pencegahan', style: AppTextStyles.sectionTitle),
              const SizedBox(height: AppSizes.p8),
              ...disease.preventionSteps.map(
                (step) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.p4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.shield_outlined, size: 16, color: AppColors.primaryGreen),
                      const SizedBox(width: AppSizes.p8),
                      Expanded(child: Text(step, style: AppTextStyles.body)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.p28),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text('Tutup Panduan', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
