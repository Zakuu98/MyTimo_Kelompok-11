import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../widgets/stored_image.dart';
import '../models/plant_summary.dart';
import '../monitoring_constants.dart';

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

                  Expanded(
                    child: SizedBox(
                      height: MonitoringConstants.plantImageSize,
                      child: Stack(
                        children: [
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
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16.0),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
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
