import 'dart:io';
import 'package:flutter/material.dart';
import '../comparison_screen.dart';
import '../models/diagnosis_summary.dart';
import '../models/progress_trend.dart';
import '../models/timeline_models.dart';
import '../monitoring_constants.dart';
import '../repositories/diagnosis_repository_interface.dart';
import '../repositories/plant_repository_interface.dart';
import '../repositories/treatment_repository_interface.dart';
import 'monitoring_date_helper.dart';

class ExaminationDetailDialog extends StatelessWidget {
  final TimelineEntry entry;

  final String plantId;

  final int totalHistory;

  final void Function(String plantId, String olderScanId, String newerScanId)? onOpenComparison;

  final void Function(String scanId)? onEnterSelectionModeWithEntry;

  final bool showDebugControls;

  final PlantRepositoryInterface? plantRepository;
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final TreatmentRepositoryInterface? treatmentRepository;
  final void Function(String plantId)? onNavigateToScan;
  final void Function(String scanId)? onOpenExamination;

  const ExaminationDetailDialog({
    super.key,
    required this.entry,
    required this.plantId,
    required this.totalHistory,
    this.onOpenComparison,
    this.onEnterSelectionModeWithEntry,
    this.showDebugControls = false,
    this.plantRepository,
    this.diagnosisRepository,
    this.treatmentRepository,
    this.onNavigateToScan,
    this.onOpenExamination,
  });

  static const double _fabSize = 72.0;
  static const double _fabIconSize = 56.0;
  static const double _sheetRadius = 30.0;
  static const double _photoHeight = 138.0;
  static const double _photoRadius = 22.0;

  static const LinearGradient _fabGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.5, 1.0],
    colors: [
      Color(0xFF106804),
      Color(0xFF178401),
      Color(0xFF389D33),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final diag = entry.diagnosis;
    final healthy = isHealthy(diag.diseaseName);

    final formattedDate = '${MonitoringDateHelper.formatDateWithTime(diag.date)} WIB';
    final hasPrevious = entry.previousDiagnosis != null;
    final canCompare = hasPrevious && totalHistory >= 2;
    final canPickOther = totalHistory >= 2;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 17.0, vertical: 24.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: _fabSize / 2),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(_sheetRadius),
                  ),
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.only(
                          top: _fabSize / 2 + 16.0,
                          left: 20.0,
                          right: 20.0,
                          bottom: 24.0,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                        Text(
                          'Detail Pemeriksaan ke-${entry.sequenceNumber}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 20.0,
                            fontWeight: FontWeight.w700,
                            height: 1.5,
                            color: Colors.black,
                          ),
                        ),

                        const SizedBox(height: 4.0),

                        Text(
                          formattedDate,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.0,
                            fontWeight: FontWeight.w400,
                            color: Color(0xFF7E7E7E),
                          ),
                        ),

                        const SizedBox(height: 14.0),

                        _buildPhotoSection(diag, healthy),

                        const SizedBox(height: 16.0),

                        _buildDetailTable(diag, healthy),

                        if (entry.note != null && entry.note!.trim().isNotEmpty) ...[
                          const Divider(color: Color(0x7D8E8E8E), height: 1.0),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            child: Text(
                              'Catatan: ${entry.note}',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.0,
                                fontWeight: FontWeight.w400,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ],

                        if (entry.treatmentSummary != null &&
                            entry.treatmentSummary!.trim().isNotEmpty) ...[
                          const Divider(color: Color(0x7D8E8E8E), height: 1.0),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            child: Text(
                              'Penanganan: ${entry.treatmentSummary}',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11.0,
                                fontWeight: FontWeight.w700,
                                color: MonitoringConstants.navActiveMonitor,
                              ),
                            ),
                          ),
                        ],

                        const Divider(color: Color(0x7D8E8E8E), height: 1.0),

                        const SizedBox(height: 10.0),

                        _buildComparatorHint(),

                        const SizedBox(height: 16.0),

                        _PrimaryCompareButton(
                          enabled: canCompare,
                          onPressed: canCompare
                              ? () {
                                  final prev = entry.previousDiagnosis!;
                                  final older = prev.date.isBefore(diag.date)
                                      ? prev.scanId
                                      : diag.scanId;
                                  final newer = prev.date.isBefore(diag.date)
                                      ? diag.scanId
                                      : prev.scanId;
                                  final navigator = Navigator.of(context);
                                  navigator.pop();
                                  if (onOpenComparison != null) {
                                    onOpenComparison!(plantId, older, newer);
                                  } else {
                                    navigator.push(
                                      MaterialPageRoute(
                                        builder: (_) => ComparisonScreen(
                                          plantId: plantId,
                                          initialOlderScanId: older,
                                          initialNewerScanId: newer,
                                          plantRepository: plantRepository ??
                                              const MockPlantRepository(initialCount: 4),
                                          diagnosisRepository: diagnosisRepository,
                                          treatmentRepository: treatmentRepository ??
                                              const MockTreatmentRepository(),
                                          showDebugControls: showDebugControls,
                                          onNavigateToScan: onNavigateToScan,
                                          onOpenExamination: onOpenExamination,
                                        ),
                                      ),
                                    );
                                  }
                                }
                              : null,
                        ),

                        const SizedBox(height: 10.0),

                        _SecondaryPickButton(
                          enabled: canPickOther,
                          onPressed: canPickOther
                              ? () {
                                  Navigator.of(context).pop();
                                  if (onEnterSelectionModeWithEntry != null) {
                                    onEnterSelectionModeWithEntry!(diag.scanId);
                                  }
                                }
                              : null,
                        ),
                      ],
                    ),
                  ),
                      Positioned(
                        top: 8.0,
                        right: 8.0,
                        child: IconButton(
                          key: const Key('close_examination_detail_button'),
                          tooltip: 'Tutup',
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Color(0xFF4B5563),
                            size: 22.0,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: const Color(0xFFF3F4F6),
                            minimumSize: const Size(34, 34),
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Positioned(
                top: 0,
                child: Container(
                  width: _fabSize,
                  height: _fabSize,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.18),
                        offset: Offset(0, 4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(7.0),
                    child: Container(
                      width: _fabIconSize,
                      height: _fabIconSize,
                      decoration: const BoxDecoration(
                        gradient: _fabGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.description_rounded,
                        color: Colors.white,
                        size: 28.0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPhotoSection(DiagnosisSummary diag, bool healthy) {
    final String? photoPath = diag.photoPath;

    Widget imageWidget;

    if (photoPath == null || photoPath.isEmpty) {
      imageWidget = Container(
        width: double.infinity,
        height: _photoHeight,
        color: const Color(0xFF0B3D0B),
        child: const Icon(
          Icons.eco_rounded,
          size: 48.0,
          color: Color(0x557AB757),
        ),
      );
    } else if (photoPath.startsWith('assets/')) {
      imageWidget = Image.asset(
        photoPath,
        width: double.infinity,
        height: _photoHeight,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: double.infinity,
          height: _photoHeight,
          color: const Color(0xFF0B3D0B),
          child: const Icon(Icons.broken_image_rounded, size: 40, color: Colors.white38),
        ),
      );
    } else {
      imageWidget = Image.file(
        File(photoPath),
        width: double.infinity,
        height: _photoHeight,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          width: double.infinity,
          height: _photoHeight,
          color: const Color(0xFF0B3D0B),
          child: const Icon(Icons.broken_image_rounded, size: 40, color: Colors.white38),
        ),
      );
    }

    final labelText = '${diag.diseaseName} ${diag.confidencePercentage}%';
    final labelBg = healthy ? const Color(0xFF178401) : const Color(0xFFD91C1C);

    return ClipRRect(
      borderRadius: BorderRadius.circular(_photoRadius),
      child: Stack(
        children: [
          imageWidget,

          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.60, 1.0],
                  colors: [
                    const Color(0xFF0B3D0B).withValues(alpha: 0.92),
                    const Color(0xFF178401).withValues(alpha: 0.55),
                    const Color(0xFF178401).withValues(alpha: 0.05),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            left: 12.0,
            bottom: 10.0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
              decoration: BoxDecoration(
                color: labelBg,
                borderRadius: BorderRadius.circular(16.0),
              ),
              child: Text(
                labelText,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailTable(DiagnosisSummary diag, bool healthy) {
    final rows = <_TableRowData>[
      _TableRowData(
        label: 'Diagnosis',
        valueText: diag.diseaseName,
        bold: true,
      ),
      _TableRowData(
        label: 'Confidence',
        valueText: '${diag.confidencePercentage}%',
      ),
      _TableRowData(
        label: 'Status validasi',
        chip: _StatusChip(
          text: 'Valid',
          bg: const Color(0xFFC5F3C1),
          textColor: const Color(0xFF178401),
        ),
      ),
      _TableRowData(
        label: 'Perubahan',
        chip: _buildTrendChip(),
      ),
    ];

    return Column(
      children: [
        for (int i = 0; i < rows.length; i++) ...[
          rows[i].buildRow(),
          if (i < rows.length - 1)
            const Divider(
              color: Color(0x7D8E8E8E),
              height: 1.0,
              thickness: 0.5,
            ),
        ],
      ],
    );
  }

  Widget _buildTrendChip() {
    if (entry.isFirst) {
      return _StatusChip(
        text: 'Pemeriksaan pertama',
        bg: const Color(0xFFECEFF1),
        textColor: const Color(0xFF455A64),
      );
    }
    switch (entry.trend) {
      case ProgressTrend.improved:
        return _StatusChip(
          text: 'Membaik',
          bg: const Color(0xFFE8F5E9),
          textColor: const Color(0xFF2E7D32),
        );
      case ProgressTrend.worsened:
        return _StatusChip(
          text: 'Memburuk',
          bg: const Color(0xFFFFEBEE),
          textColor: const Color(0xFFC62828),
        );
      case ProgressTrend.same:
      case null:
        return _StatusChip(
          text: 'Tetap',
          bg: const Color(0xFFECEFF1),
          textColor: const Color(0xFF455A64),
        );
    }
  }

  Widget _buildComparatorHint() {
    if (entry.previousDiagnosis == null) {
      return const Text(
        'Belum ada pemeriksaan sebelumnya',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11.0,
          fontWeight: FontWeight.w400,
          color: Color(0xA3000000),
        ),
      );
    }

    final prev = entry.previousDiagnosis!;
    final prevSeq = entry.previousSequenceNumber!;
    final prevDate = MonitoringDateHelper.formatShortDate(prev.date);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.compare_arrows_rounded, size: 14.0, color: Color(0xA3000000)),
        const SizedBox(width: 4.0),
        Flexible(
          child: Text(
            'Pembanding otomatis: Pemeriksaan ke-$prevSeq · $prevDate',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.0,
              fontWeight: FontWeight.w400,
              color: Color(0xA3000000),
            ),
          ),
        ),
      ],
    );
  }
}

class _TableRowData {
  final String label;
  final String? valueText;
  final bool bold;
  final Widget? chip;

  _TableRowData({
    required this.label,
    this.valueText,
    this.bold = false,
    this.chip,
  });

  Widget buildRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.0,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),
          if (chip case final c?) ...[
            const SizedBox(width: 12.0),
            Flexible(child: c),
          ] else if (valueText case final v?) ...[
            const SizedBox(width: 12.0),
            Flexible(
              child: Text(
                v,
                textAlign: TextAlign.end,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.0,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  color: Colors.black,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String text;
  final Color bg;
  final Color textColor;

  const _StatusChip({
    required this.text,
    required this.bg,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11.0),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _PrimaryCompareButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onPressed;

  const _PrimaryCompareButton({required this.enabled, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: enabled
              ? MonitoringConstants.filterChipActiveGradient
              : const LinearGradient(colors: [Color(0xFFBDBDBD), Color(0xFFBDBDBD)]),
          borderRadius: BorderRadius.circular(20.0),
          boxShadow: enabled
              ? const [
                  BoxShadow(
                    color: Color.fromRGBO(0, 38, 0, 0.22),
                    offset: Offset(0, 6),
                    blurRadius: 14,
                  ),
                ]
              : null,
        ),
        child: ElevatedButton.icon(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            disabledForegroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48.0),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
          ),
          icon: const Icon(Icons.compare_arrows_rounded, size: 18.0),
          label: const Text(
            'Bandingkan dengan Sebelumnya',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryPickButton extends StatelessWidget {
  final bool enabled;
  final VoidCallback? onPressed;

  const _SecondaryPickButton({required this.enabled, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(double.infinity, 44.0),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
        side: BorderSide(
          color: enabled ? MonitoringConstants.primaryActionGreen : const Color(0xFFD1D5DB),
          width: 1.5,
        ),
        foregroundColor: enabled ? MonitoringConstants.primaryActionGreen : const Color(0xFF9E9E9E),
        backgroundColor: Colors.white,
      ),
      icon: const Icon(Icons.tune_rounded, size: 16.0),
      label: const Text(
        'Pilih Pembanding Lain',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.0,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
