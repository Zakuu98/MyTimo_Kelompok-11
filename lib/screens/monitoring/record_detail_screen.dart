import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import 'models/diagnosis_summary.dart';
import 'models/monitoring_record_models.dart';
import 'models/plant_summary.dart';
import 'models/progress_trend.dart';
import 'models/record_detail_models.dart';
import 'models/statistics_models.dart';
import 'models/timeline_models.dart';
import 'monitoring_constants.dart';
import 'monitoring_record_form_screen.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'repositories/monitoring_record_repository_interface.dart';
import 'repositories/plant_repository_interface.dart';
import 'widgets/delete_record_dialog.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_date_helper.dart';
import 'widgets/monitoring_sub_header.dart';

/// Halaman 31e_Detail_Record.
///
/// Hasil `Navigator.pop`:
/// - `true` bila record dihapus dari halaman ini.
/// - tanpa hasil (null) bila kembali biasa.
class RecordDetailScreen extends StatefulWidget {
  final String recordId;
  final PlantRepositoryInterface plantRepository;
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final MonitoringRecordRepositoryInterface? recordRepository;
  final bool showDebugControls;

  /// Callback ke form Edit Record (dibuat di halaman berikutnya).
  final Future<void> Function(MonitoringRecord record)? onEditRecord;

  const RecordDetailScreen({
    super.key,
    required this.recordId,
    this.plantRepository = const MockPlantRepository(initialCount: 4),
    this.diagnosisRepository,
    this.recordRepository,
    this.showDebugControls = false,
    this.onEditRecord,
  });

  @override
  State<RecordDetailScreen> createState() => _RecordDetailScreenState();
}

class _RecordDetailScreenState extends State<RecordDetailScreen> {
  late final DiagnosisRepositoryInterface _defaultDiagnosisRepo;

  DiagnosisRepositoryInterface get _diagnosisRepo =>
      widget.diagnosisRepository ?? _defaultDiagnosisRepo;

  MonitoringRecordRepositoryInterface get _recordRepo =>
      widget.recordRepository ?? InMemoryMonitoringRecordRepository.shared;

  bool _isLoading = true;
  bool _isBusy = false;
  RecordDetailData? _data;

  @override
  void initState() {
    super.initState();
    _defaultDiagnosisRepo = MockDiagnosisRepository();
    _reload();
  }

  /// Memuat ulang record, tanaman, dan diagnosis terkait.
  Future<void> _reload() async {
    if (mounted) setState(() => _isLoading = true);

    RecordDetailData? result;
    try {
      final record = await _recordRepo.getRecord(widget.recordId);
      if (record != null) {
        final plants = await widget.plantRepository.getPlantSummaries();
        PlantSummary? plant;
        for (final p in plants) {
          if (p.id == record.plantId) {
            plant = p;
            break;
          }
        }
        DiagnosisSummary? diagnosis;
        if (record.linkedScanId != null) {
          diagnosis = await _diagnosisRepo.getDiagnosisByScanId(record.linkedScanId!);
        }
        result = RecordDetailData(
          record: record,
          plant: plant ?? PlantSummary(id: record.plantId, name: 'Tanaman'),
          diagnosis: diagnosis,
        );
      }
    } catch (_) {
      result = null;
    }

    if (mounted) {
      setState(() {
        _data = result;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleEdit() async {
    final data = _data;
    if (data == null || _isBusy) return;

    setState(() => _isBusy = true);
    bool? saved;
    try {
      if (widget.onEditRecord != null) {
        await widget.onEditRecord!(data.record);
      } else {
        saved = await Navigator.push<bool>(
          context,
          MaterialPageRoute(
            builder: (_) => MonitoringRecordFormScreen(
              plantId: data.record.plantId,
              recordId: data.record.id,
              plantRepository: widget.plantRepository,
              diagnosisRepository: _diagnosisRepo,
              recordRepository: _recordRepo,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }

    if (!mounted) return;
    await _reload();
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perubahan disimpan'),
          backgroundColor: MonitoringConstants.primaryActionGreen,
        ),
      );
    }
  }

  Future<void> _handleDelete() async {
    final data = _data;
    if (data == null || _isBusy) return;

    setState(() => _isBusy = true);
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => DeleteRecordDialog(
        record: data.record,
        onConfirmDelete: () => _recordRepo.deleteRecord(data.record.id),
      ),
    );
    if (!mounted) return;
    setState(() => _isBusy = false);

    if (deleted == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;

    return Scaffold(
      backgroundColor: MonitoringConstants.screenBackground,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            MonitoringSubHeader(
              title: 'Detail Record',
              onBackTap: () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.p24,
                  vertical: AppSizes.p16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 64.0),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: MonitoringConstants.primaryActionGreen,
                          ),
                        ),
                      )
                    else if (data == null)
                      _buildNotFoundState()
                    else ...[
                      _buildPlantCard(data.plant),
                      if (data.hasLinkedExamination) ...[
                        const SizedBox(height: AppSizes.p16),
                        _buildPhoto(data.diagnosis!.photoPath),
                      ],
                      const SizedBox(height: AppSizes.p16),
                      _buildDetailCard(data),
                      const SizedBox(height: AppSizes.p16),
                      _buildNoteCard(data.record.note),
                      const SizedBox(height: AppSizes.p20),
                      _buildActionButtons(),
                    ],
                    const SizedBox(
                      height: AppSizes.p24 + MonitoringConstants.bottomNavProtrusionHeight,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: MonitoringBottomNavBar(
        activeIndex: 4,
        onTabSelected: (index) {
          if (index == 0) {
            Navigator.pushReplacementNamed(context, '/home');
          } else if (index != 4) {
            Navigator.pop(context);
          }
        },
      ),
    );
  }

  BoxDecoration get _whiteCard => BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      );

  Widget _buildPlantCard(PlantSummary plant) {
    final age = calculateAgeInHst(plant.plantedDate);

    return Container(
      constraints: const BoxConstraints(
        minHeight: MonitoringConstants.comparisonSelectorHeight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p14),
      decoration: _whiteCard,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  plant.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
                if (age != null) ...[
                  const SizedBox(height: AppSizes.p4),
                  Text(
                    'Umur $age HST',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      color: MonitoringConstants.plantLabelColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (plant.isActive) ...[
            const SizedBox(width: AppSizes.p8),
            _chip(
              'Aktif Pantau',
              MonitoringConstants.activeBadgeBg,
              MonitoringConstants.activeBadgeText,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPhoto(String? photoPath) {
    Widget image;
    if (photoPath == null || photoPath.isEmpty) {
      image = _photoPlaceholder();
    } else if (photoPath.startsWith('assets/')) {
      image = Image.asset(
        photoPath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _photoPlaceholder(),
      );
    } else if (kIsWeb) {
      image = _photoPlaceholder();
    } else {
      image = Image.file(
        File(photoPath),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _photoPlaceholder(),
      );
    }

    return ClipRRect(
      key: const Key('record_detail_photo'),
      borderRadius: BorderRadius.circular(MonitoringConstants.recordDetailPhotoRadius),
      child: SizedBox(
        height: MonitoringConstants.recordDetailPhotoHeight,
        width: double.infinity,
        child: image,
      ),
    );
  }

  Widget _photoPlaceholder() {
    return Container(
      color: MonitoringConstants.comparisonPhotoPlaceholderBg,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_rounded,
        size: 48.0,
        color: MonitoringConstants.comparisonPhotoPlaceholderIcon,
      ),
    );
  }

  Widget _buildDetailCard(RecordDetailData data) {
    final rows = resolveDetailRows(data);
    final diag = data.diagnosis;
    final children = <Widget>[];

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      switch (row) {
        case RecordDetailRow.date:
          children.add(_row(
            'Tanggal pemeriksaan',
            _valueText(MonitoringDateHelper.formatLongDate(data.record.date)),
          ));
          if (!data.hasLinkedExamination) {
            children.add(_buildUnlinkedNote(data.record.conditionLabel));
          }
          break;
        case RecordDetailRow.disease:
          final name = isHealthy(diag!.diseaseName)
              ? 'Sehat'
              : diseaseDisplayLabel(diag.diseaseName);
          children.add(_row('Penyakit', _valueText(name)));
          break;
        case RecordDetailRow.confidence:
          children.add(_row('Confidence', _valueText('${diag!.confidencePercentage}%')));
          break;
        case RecordDetailRow.validation:
          children.add(_row(
            'Status validasi',
            _chip('Valid', MonitoringConstants.trendImprovedBg,
                MonitoringConstants.trendImprovedText),
          ));
          break;
        case RecordDetailRow.progress:
          children.add(_row('Status perkembangan', _statusChip(data.record.status)));
          break;
      }
      if (i < rows.length - 1) {
        children.add(const Divider(
          height: 1.0,
          thickness: 1.0,
          color: MonitoringConstants.recapRowDividerColor,
        ));
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p4),
      decoration: _whiteCard,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }

  Widget _buildUnlinkedNote(String? conditionLabel) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.p10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Tidak terkait pemeriksaan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.0,
              color: MonitoringConstants.plantLabelColor,
            ),
          ),
          if (conditionLabel != null && conditionLabel.trim().isNotEmpty) ...[
            const SizedBox(height: AppSizes.p6),
            Row(
              children: [
                const Text(
                  'Kondisi',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.0,
                    color: MonitoringConstants.plantLabelColor,
                  ),
                ),
                const Spacer(),
                _valueText(conditionLabel),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _row(String label, Widget value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSizes.p12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.0,
                color: MonitoringConstants.plantLabelColor,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.p8),
          Flexible(child: Align(alignment: Alignment.centerRight, child: value)),
        ],
      ),
    );
  }

  Widget _valueText(String text) {
    return Text(
      text,
      textAlign: TextAlign.right,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 12.0,
        fontWeight: FontWeight.w700,
        color: Colors.black,
      ),
    );
  }

  Widget _chip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(11.0)),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _statusChip(RecordStatus status) {
    switch (status) {
      case RecordStatus.improved:
        return _chip(recordStatusLabel(status), MonitoringConstants.trendImprovedBg,
            MonitoringConstants.trendImprovedText);
      case RecordStatus.worsened:
        return _chip(recordStatusLabel(status), MonitoringConstants.trendWorsenedBg,
            MonitoringConstants.trendWorsenedText);
      case RecordStatus.same:
        return _chip(recordStatusLabel(status), MonitoringConstants.trendSameBg,
            MonitoringConstants.trendSameText);
    }
  }

  Widget _buildNoteCard(String note) {
    final isEmpty = note.trim().isEmpty;

    return Container(
      padding: const EdgeInsets.all(AppSizes.p16),
      decoration: _whiteCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Catatan Evaluasi',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.0,
              color: MonitoringConstants.plantLabelColor,
            ),
          ),
          const SizedBox(height: AppSizes.p10),
          Text(
            isEmpty ? 'Tidak ada catatan' : note,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.0,
              fontStyle: isEmpty ? FontStyle.italic : FontStyle.normal,
              height: MonitoringConstants.recordDetailNoteLineHeight,
              letterSpacing: MonitoringConstants.recordDetailNoteLetterSpacing,
              color: isEmpty
                  ? MonitoringConstants.plantLabelColor
                  : Colors.black.withValues(alpha: 0.91),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    final radius = BorderRadius.circular(MonitoringConstants.recordDetailActionRadius);

    return Row(
      children: [
        Expanded(
          child: Container(
            height: MonitoringConstants.recordDetailActionHeight,
            decoration: BoxDecoration(
              color: MonitoringConstants.recapPrintButtonBg,
              borderRadius: radius,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: _isBusy ? null : _handleEdit,
                borderRadius: radius,
                child: const Center(
                  child: Text(
                    'Edit Record',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: MonitoringConstants.recapPrintButtonText,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.p12),
        Expanded(
          child: Container(
            height: MonitoringConstants.recordDetailActionHeight,
            decoration: BoxDecoration(
              gradient: MonitoringConstants.deleteConfirmGradient,
              borderRadius: radius,
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: _isBusy ? null : _handleDelete,
                borderRadius: radius,
                child: const Center(
                  child: Text(
                    'Hapus',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textWhite,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotFoundState() {
    return Container(
      padding: const EdgeInsets.all(AppSizes.p24),
      decoration: _whiteCard,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.search_off_rounded,
            size: 48.0,
            color: MonitoringConstants.plantLabelColor,
          ),
          const SizedBox(height: AppSizes.p12),
          const Text(
            'Record tidak ditemukan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: MonitoringConstants.emptyTitleColor,
            ),
          ),
          const SizedBox(height: AppSizes.p6),
          const Text(
            'Record ini mungkin sudah dihapus.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.0,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.p16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: MonitoringConstants.primaryActionGreen,
              foregroundColor: AppColors.textWhite,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(MonitoringConstants.comparisonActionRadius),
              ),
            ),
            child: const Text('Kembali', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}
