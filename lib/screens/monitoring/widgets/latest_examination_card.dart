import 'package:flutter/material.dart';
import '../../../widgets/stored_image.dart';
import '../models/diagnosis_summary.dart';
import '../models/progress_trend.dart';
import '../monitoring_constants.dart';
import 'monitoring_date_helper.dart';

class LatestExaminationCard extends StatelessWidget {
  final DiagnosisSummary diagnosis;
  final ProgressTrend? trend;
  final String? activeTreatment;
  final ValueChanged<String>? onTap;

  const LatestExaminationCard({
    super.key,
    required this.diagnosis,
    this.trend,
    this.activeTreatment,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDateTime = MonitoringDateHelper.formatDateWithTime(diagnosis.date);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(MonitoringConstants.latestExamCardRadius),
      child: InkWell(
        onTap: () => onTap?.call(diagnosis.scanId),
        borderRadius: BorderRadius.circular(MonitoringConstants.latestExamCardRadius),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 76.0),
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(MonitoringConstants.latestExamCardRadius),
            boxShadow: MonitoringConstants.featureCardShadow,
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(MonitoringConstants.latestExamPhotoRadius),
                child: Container(
                  width: MonitoringConstants.latestExamPhotoSize,
                  height: MonitoringConstants.latestExamPhotoSize,
                  color: MonitoringConstants.activeBadgeBg,
                  child: diagnosis.photoPath != null && diagnosis.photoPath!.isNotEmpty
                      ? StoredImage(
                          path: diagnosis.photoPath!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildPlaceholder(),
                        )
                      : _buildPlaceholder(),
                ),
              ),

              const SizedBox(width: 14.0),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '$formattedDateTime • ${diagnosis.diseaseName}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.0,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (trend != null) ...[
                          const SizedBox(width: 6.0),
                          _buildTrendBadge(trend!),
                        ],
                      ],
                    ),

                    if (activeTreatment != null && activeTreatment!.trim().isNotEmpty) ...[
                      const SizedBox(height: 4.0),
                      Text(
                        'Treatment aktif: $activeTreatment',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11.0,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF8E8E8E),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(width: 8.0),

              const Icon(
                Icons.chevron_right_rounded,
                size: 20.0,
                color: Color(0xFF8E8E8E),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendBadge(ProgressTrend trend) {
    Color bg;
    Color text;
    switch (trend) {
      case ProgressTrend.improved:
        bg = MonitoringConstants.trendImprovedBg;
        text = MonitoringConstants.trendImprovedText;
        break;
      case ProgressTrend.worsened:
        bg = MonitoringConstants.trendWorsenedBg;
        text = MonitoringConstants.trendWorsenedText;
        break;
      case ProgressTrend.same:
        bg = MonitoringConstants.trendSameBg;
        text = MonitoringConstants.trendSameText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6.0),
      ),
      child: Text(
        trend.badgeLabel,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Icon(
        Icons.energy_savings_leaf_rounded,
        size: 28.0,
        color: MonitoringConstants.navActiveMonitor,
      ),
    );
  }
}
