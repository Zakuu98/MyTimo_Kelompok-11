import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import 'models/comparison_models.dart';
import 'models/diagnosis_summary.dart';
import 'models/monitoring_record_models.dart';
import 'models/plant_summary.dart';
import 'models/progress_trend.dart';
import 'models/timeline_models.dart';
import 'monitoring_constants.dart';
import 'monitoring_record_form_screen.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'repositories/monitoring_record_repository_interface.dart';
import 'repositories/plant_repository_interface.dart';
import 'repositories/treatment_repository_interface.dart';
import 'widgets/comparison_validation_view.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_date_helper.dart';
import 'widgets/monitoring_gradient_button.dart';
import 'widgets/monitoring_sub_header.dart';

enum _ActiveComparisonDropdown { none, pointA, pointB }

/// Halaman 29_Perbandingan: Perbandingan dua pemeriksaan tanaman (Titik A dan Titik B).
///
/// Dapat dibuka dari:
/// a) Kartu "Perbandingan" di Dashboard Kondisi 4 (tanpa scanId awal -> 2 terbaru)
/// b) Bar "Bandingkan 2 Pemeriksaan" di mode pilih Timeline (dengan scanId lama & baru)
/// c) Tombol "Bandingkan dengan Sebelumnya" di dialog Detail Pemeriksaan (28a)
class ComparisonScreen extends StatefulWidget {
  final String plantId;
  final String? initialOlderScanId;
  final String? initialNewerScanId;
  final PlantRepositoryInterface plantRepository;
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final TreatmentRepositoryInterface treatmentRepository;
  final MonitoringRecordRepositoryInterface? recordRepository;
  final bool showDebugControls;

  /// Parameter opsional untuk pengujian/skenario pemeriksaan yang sudah dipindai
  /// tetapi belum memiliki hasil diagnosis valid.
  final Set<String> pendingDiagnosisScanIds;
  final DateTime? missingDiagnosisDate;

  final void Function(String plantId)? onNavigateToScan;
  final void Function(String scanId)? onOpenExamination;

  /// Callback ketika tombol "Simpan ke Rekap Perkembangan" ditekan.
  /// Parameter: `(plantId, olderScanId, newerScanId, trend)`.
  final void Function(
    String plantId,
    String olderScanId,
    String newerScanId,
    ProgressTrend trend,
  )? onSaveToRecap;

  const ComparisonScreen({
    super.key,
    required this.plantId,
    this.initialOlderScanId,
    this.initialNewerScanId,
    this.plantRepository = const MockPlantRepository(initialCount: 4),
    this.diagnosisRepository,
    this.treatmentRepository = const MockTreatmentRepository(),
    this.recordRepository,
    this.showDebugControls = false,
    this.pendingDiagnosisScanIds = const {},
    this.missingDiagnosisDate,
    this.onNavigateToScan,
    this.onOpenExamination,
    this.onSaveToRecap,
  });

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  late final DiagnosisRepositoryInterface _defaultDiagnosisRepo;

  DiagnosisRepositoryInterface get _effectiveDiagnosisRepo =>
      widget.diagnosisRepository ?? _defaultDiagnosisRepo;

  bool _isLoading = true;
  String _plantName = 'Tanaman';
  List<DiagnosisSummary> _rawHistory = [];
  List<TimelineEntry> _entries = [];

  String? _selectedOlderScanId;
  String? _selectedNewerScanId;

  ComparisonStatus _status = ComparisonStatus.notEnoughData;
  ComparisonResult? _comparisonResult;
  String? _missingScanId;
  DateTime? _missingScanDate;

  _ActiveComparisonDropdown _activeDropdown = _ActiveComparisonDropdown.none;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _defaultDiagnosisRepo = MockDiagnosisRepository();
    _loadComparisonData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadComparisonData() async {
    setState(() => _isLoading = true);

    try {
      final plants = await widget.plantRepository.getPlantSummaries();
      PlantSummary? matchedPlant;
      for (final p in plants) {
        if (p.id == widget.plantId) {
          matchedPlant = p;
          break;
        }
      }
      _plantName = matchedPlant?.name ?? 'Tanaman';

      final rawHistory =
          await _effectiveDiagnosisRepo.getDiagnosisHistory(widget.plantId);
      _rawHistory = rawHistory;

      final treatmentsMap = <String, String?>{};
      for (final diag in rawHistory) {
        treatmentsMap[diag.scanId] =
            await widget.treatmentRepository.getTreatmentSummaryForScan(diag.scanId);
      }

      _entries = buildTimelineEntries(
        rawHistory,
        scanTreatments: treatmentsMap,
      );

      _initializeSelectionFromArgs();
      _recomputeComparison();
    } catch (_) {
      _rawHistory = [];
      _entries = [];
      _selectedOlderScanId = null;
      _selectedNewerScanId = null;
      _status = ComparisonStatus.notEnoughData;
      _comparisonResult = null;
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _initializeSelectionFromArgs() {
    final initOlder = widget.initialOlderScanId;
    final initNewer = widget.initialNewerScanId;

    if (initOlder != null && initNewer != null) {
      _selectedOlderScanId = initOlder;
      _selectedNewerScanId = initNewer;
      return;
    }

    if (initOlder != null || initNewer != null) {
      final provided = (initOlder ?? initNewer)!;
      if (_entries.length >= 2) {
        final other = _entries.firstWhere(
          (e) => e.diagnosis.scanId != provided,
          orElse: () => _entries.first,
        );
        _selectedOlderScanId = provided;
        _selectedNewerScanId = other.diagnosis.scanId;
      } else {
        _selectedOlderScanId = provided;
        _selectedNewerScanId = null;
      }
      return;
    }

    _setDefaultTwoLatest();
  }

  void _setDefaultTwoLatest() {
    if (_entries.length >= 2) {
      // _entries terurut dari terbaru (0) ke terlama (N-1)
      // Default: Titik A = kedua terbaru, Titik B = terbaru
      _selectedOlderScanId = _entries[1].diagnosis.scanId;
      _selectedNewerScanId = _entries[0].diagnosis.scanId;
    } else if (_entries.length == 1) {
      _selectedOlderScanId = _entries[0].diagnosis.scanId;
      _selectedNewerScanId = null;
    } else {
      _selectedOlderScanId = null;
      _selectedNewerScanId = null;
    }
  }

  void _recomputeComparison() {
    var status = resolveComparisonStatus(
      _rawHistory,
      _selectedOlderScanId,
      _selectedNewerScanId,
      pendingDiagnosisScanIds: widget.pendingDiagnosisScanIds,
    );

    // Apabila terjadi sameExam sedangkan tersedia >= 2 pemeriksaan, ganti otomatis salah satu.
    if (status == ComparisonStatus.sameExam && _entries.length >= 2) {
      final currentId = _selectedOlderScanId;
      final alternative = _entries.firstWhere(
        (e) => e.diagnosis.scanId != currentId,
      );
      _selectedNewerScanId = alternative.diagnosis.scanId;
      status = resolveComparisonStatus(
        _rawHistory,
        _selectedOlderScanId,
        _selectedNewerScanId,
        pendingDiagnosisScanIds: widget.pendingDiagnosisScanIds,
      );
    }

    _status = status;

    if (status == ComparisonStatus.ready &&
        _selectedOlderScanId != null &&
        _selectedNewerScanId != null) {
      final result = buildComparison(
        _entries,
        _selectedOlderScanId!,
        _selectedNewerScanId!,
      );
      _comparisonResult = result;
      if (result != null) {
        // Pastikan state dropdown mengikuti urutan kronologis (A selalu lebih lama)
        _selectedOlderScanId = result.older.diagnosis.scanId;
        _selectedNewerScanId = result.newer.diagnosis.scanId;
      }
      _missingScanId = null;
      _missingScanDate = null;
    } else {
      _comparisonResult = null;
      if (status == ComparisonStatus.missingDiagnosis) {
        _resolveMissingDiagnosisMeta();
      } else {
        _missingScanId = null;
        _missingScanDate = null;
      }
    }
  }

  void _resolveMissingDiagnosisMeta() {
    String? candidateId;
    DateTime? candidateDate;

    for (final id in [_selectedOlderScanId, _selectedNewerScanId]) {
      if (id == null) continue;
      if (widget.pendingDiagnosisScanIds.contains(id)) {
        candidateId = id;
        candidateDate = widget.missingDiagnosisDate;
        break;
      }
      for (final diag in _rawHistory) {
        if (diag.scanId == id &&
            (diag.diseaseName.trim().isEmpty || diag.confidence <= 0)) {
          candidateId = id;
          candidateDate = diag.date;
          break;
        }
      }
      if (candidateId != null) break;
    }

    _missingScanId = candidateId;
    _missingScanDate = candidateDate ?? widget.missingDiagnosisDate;
  }

  void _handleDropdownItemTap(String pickedScanId) {
    final active = _activeDropdown;
    setState(() {
      _activeDropdown = _ActiveComparisonDropdown.none;
      if (active == _ActiveComparisonDropdown.pointA) {
        _selectedOlderScanId = pickedScanId;
      } else if (active == _ActiveComparisonDropdown.pointB) {
        _selectedNewerScanId = pickedScanId;
      }
      _recomputeComparison();
    });
  }

  void _resetToDefaultPair() {
    setState(() {
      _activeDropdown = _ActiveComparisonDropdown.none;
      _setDefaultTwoLatest();
      _recomputeComparison();
    });
  }

  Future<void> _handleSaveToRecap() async {
    final result = _comparisonResult;
    if (result == null) return;

    final olderId = result.older.diagnosis.scanId;
    final newerId = result.newer.diagnosis.scanId;

    if (widget.onSaveToRecap != null) {
      widget.onSaveToRecap!(widget.plantId, olderId, newerId, result.trend);
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MonitoringRecordFormScreen(
          plantId: widget.plantId,
          initialDate: result.newer.diagnosis.date,
          initialLinkedScanId: newerId,
          initialStatus: recordStatusFromTrend(result.trend),
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          recordRepository:
              widget.recordRepository ?? InMemoryMonitoringRecordRepository.shared,
        ),
      ),
    );

    if (!mounted) return;
    if (saved == true) {
      await _loadComparisonData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Record monitoring disimpan'),
            backgroundColor: MonitoringConstants.primaryActionGreen,
          ),
        );
      }
    }
  }

  TimelineEntry? _findEntry(String? scanId) {
    if (scanId == null) return null;
    for (final entry in _entries) {
      if (entry.diagnosis.scanId == scanId) return entry;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final showSaveButton =
        !_isLoading && _status == ComparisonStatus.ready && _comparisonResult != null;
    final showPickerCard = !_isLoading && _entries.isNotEmpty;

    return Scaffold(
      backgroundColor: MonitoringConstants.screenBackground,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // 1. Header Sub-Halaman
            MonitoringSubHeader(
              title: 'Perbandingan Pemeriksaan',
              onBackTap: () => Navigator.pop(context),
            ),

            // 2. Area Konten Utama + Floating Save Button + Popup Dropdown
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    controller: _scrollController,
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
                        else ...[
                          // Kartu Pemilih Titik A & Titik B (tampil bila ada riwayat)
                          if (showPickerCard) ...[
                            _buildSelectorCard(),
                            const SizedBox(height: AppSizes.p16),
                          ],

                          // Konten Utama: Siap Banding vs Tampilan Validasi
                          if (_status == ComparisonStatus.ready &&
                              _comparisonResult != null) ...[
                            _buildPhotoComparisonRow(_comparisonResult!),
                            const SizedBox(height: AppSizes.p16),
                            _buildAnalysisCard(_comparisonResult!),
                          ] else
                            _buildValidationSection(),
                        ],

                        // Padding bawah agar konten terakhir tidak tertutup tombol Simpan / bottom nav
                        SizedBox(
                          height: showSaveButton
                              ? MonitoringConstants.selectionBarHeight
                              : AppSizes.p24,
                        ),
                      ],
                    ),
                  ),

                  // Tombol Bawah "Simpan ke Rekap Perkembangan" tepat di atas BottomNavBar
                  if (showSaveButton)
                    Positioned(
                      left: 0.0,
                      right: 0.0,
                      bottom: 0.0,
                      child: _buildSaveBottomBar(),
                    ),

                  // Backdrop Redup saat Dropdown Titik A / Titik B Terbuka
                  if (_activeDropdown != _ActiveComparisonDropdown.none)
                    Positioned.fill(
                      child: GestureDetector(
                        onTap: () => setState(
                          () => _activeDropdown = _ActiveComparisonDropdown.none,
                        ),
                        child: Container(
                          color: Colors.black.withValues(alpha: 0.40),
                        ),
                      ),
                    ),

                  // Menu Popup Pilihan Pemeriksaan di Bawah Kartu Pemilih
                  if (_activeDropdown != _ActiveComparisonDropdown.none &&
                      _entries.isNotEmpty)
                    Positioned(
                      top: AppSizes.p16 +
                          MonitoringConstants.comparisonSelectorHeight +
                          AppSizes.p8,
                      left: AppSizes.p24,
                      right: AppSizes.p24,
                      child: _buildDropdownMenu(),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),

      // Bottom Navigation Bar dengan Tab Monitor Aktif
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

  /// Kartu pemilih dua pemeriksaan berdampingan: "TITIK A (SEBELUM)" & "TITIK B (SESUDAH)".
  Widget _buildSelectorCard() {
    final entryA = _findEntry(_selectedOlderScanId);
    final entryB = _findEntry(_selectedNewerScanId);
    final canOpenDropdown = _entries.length >= 2;

    return Container(
      constraints: const BoxConstraints(
        minHeight: MonitoringConstants.comparisonSelectorHeight,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Row(
        children: [
          // Kolom Kiri: TITIK A (SEBELUM)
          Expanded(
            child: _buildSelectorSlot(
              label: 'TITIK A (SEBELUM)',
              entry: entryA,
              isOpen: _activeDropdown == _ActiveComparisonDropdown.pointA,
              enabled: canOpenDropdown,
              onTap: () {
                setState(() {
                  _activeDropdown =
                      _activeDropdown == _ActiveComparisonDropdown.pointA
                          ? _ActiveComparisonDropdown.none
                          : _ActiveComparisonDropdown.pointA;
                });
              },
            ),
          ),

          // Divider Vertikal Pemisah
          Container(
            width: 1.0,
            height: MonitoringConstants.comparisonSelectorDividerHeight,
            color: MonitoringConstants.emptyCardBorder,
          ),

          // Kolom Kanan: TITIK B (SESUDAH)
          Expanded(
            child: _buildSelectorSlot(
              label: 'TITIK B (SESUDAH)',
              entry: entryB,
              isOpen: _activeDropdown == _ActiveComparisonDropdown.pointB,
              enabled: canOpenDropdown,
              onTap: () {
                setState(() {
                  _activeDropdown =
                      _activeDropdown == _ActiveComparisonDropdown.pointB
                          ? _ActiveComparisonDropdown.none
                          : _ActiveComparisonDropdown.pointB;
                });
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectorSlot({
    required String label,
    required TimelineEntry? entry,
    required bool isOpen,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    final valueText = entry != null
        ? '${MonitoringDateHelper.formatDayMonth(entry.diagnosis.date)} (Scan #${entry.sequenceNumber})'
        : 'Pilih Scan';

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.p16,
          vertical: AppSizes.p12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                color: MonitoringConstants.plantLabelColor,
              ),
            ),
            const SizedBox(height: 6.0),
            Row(
              children: [
                Expanded(
                  child: Text(
                    valueText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: entry != null
                          ? Colors.black
                          : MonitoringConstants.plantLabelColor,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.p4),
                AnimatedRotation(
                  turns: isOpen ? 0.5 : 0.0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16.0,
                    color: enabled
                        ? MonitoringConstants.plantLabelColor
                        : const Color(0xFFD1D5DB),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Menu dropdown popup dengan gaya yang konsisten dengan MonitoredPlantDropdownMenu.
  Widget _buildDropdownMenu() {
    final isPointA = _activeDropdown == _ActiveComparisonDropdown.pointA;
    final currentSlotScanId =
        isPointA ? _selectedOlderScanId : _selectedNewerScanId;
    final otherSlotScanId =
        isPointA ? _selectedNewerScanId : _selectedOlderScanId;

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxHeight: 280.0),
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
      padding: const EdgeInsets.symmetric(vertical: AppSizes.p8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Text(
              isPointA ? 'PILIH TITIK A (SEBELUM)' : 'PILIH TITIK B (SESUDAH)',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.0,
                fontWeight: FontWeight.w700,
                color: MonitoringConstants.plantLabelColor,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: _entries.map((entry) {
                  final scanId = entry.diagnosis.scanId;
                  final isSelectedHere = scanId == currentSlotScanId;
                  final isSelectedInOther = scanId == otherSlotScanId;

                  final itemLabel =
                      '${MonitoringDateHelper.formatShortDate(entry.diagnosis.date)} '
                      '(Scan #${entry.sequenceNumber}) - ${entry.diagnosis.diseaseName}';

                  return InkWell(
                    onTap: isSelectedInOther
                        ? null
                        : () => _handleDropdownItemTap(scanId),
                    child: Container(
                      width: double.infinity,
                      color: isSelectedHere
                          ? AppColors.primaryGreenSoft.withValues(alpha: 0.35)
                          : (isSelectedInOther
                              ? const Color(0xFFF3F4F6)
                              : Colors.transparent),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.p16,
                        vertical: AppSizes.p12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              itemLabel,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.0,
                                fontWeight: isSelectedHere
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isSelectedInOther
                                    ? AppColors.textMuted
                                    : (isSelectedHere
                                        ? MonitoringConstants.primaryActionGreen
                                        : AppColors.textPrimary),
                              ),
                            ),
                          ),
                          if (isSelectedHere) ...[
                            const SizedBox(width: AppSizes.p8),
                            const Icon(
                              Icons.check_circle_rounded,
                              color: MonitoringConstants.primaryActionGreen,
                              size: 18.0,
                            ),
                          ] else if (isSelectedInOther) ...[
                            const SizedBox(width: AppSizes.p8),
                            Icon(
                              Icons.block_rounded,
                              color: AppColors.textMuted.withValues(alpha: 0.7),
                              size: 16.0,
                            ),
                          ],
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
    );
  }

  /// Dua kartu foto pemeriksaan berdampingan (Titik A di kiri, Titik B di kanan).
  Widget _buildPhotoComparisonRow(ComparisonResult result) {
    final trendBadge = _trendChipColors(result.trend);
    final olderDayMonth = MonitoringDateHelper.formatDayMonth(result.older.diagnosis.date);
    final newerDayMonth = MonitoringDateHelper.formatDayMonth(result.newer.diagnosis.date);

    return Row(
      children: [
        // Foto Titik A (Sebelum) - Chip tanggal netral
        Expanded(
          child: _buildPhotoCard(
            diagnosis: result.older.diagnosis,
            isHealthyDiagnosis: result.olderHealthy,
            topChipLabel: olderDayMonth,
            topChipBg: MonitoringConstants.trendSameBg,
            topChipTextColor: MonitoringConstants.trendSameText,
          ),
        ),
        const SizedBox(width: AppSizes.p12),
        // Foto Titik B (Sesudah) - Chip tanggal + tren (Membaik/Memburuk/Tetap)
        Expanded(
          child: _buildPhotoCard(
            diagnosis: result.newer.diagnosis,
            isHealthyDiagnosis: result.newerHealthy,
            topChipLabel: '$newerDayMonth (${trendBadge.label})',
            topChipBg: trendBadge.bg,
            topChipTextColor: trendBadge.textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoCard({
    required DiagnosisSummary diagnosis,
    required bool isHealthyDiagnosis,
    required String topChipLabel,
    required Color topChipBg,
    required Color topChipTextColor,
  }) {
    final captionBg = isHealthyDiagnosis
        ? MonitoringConstants.comparisonCaptionHealthyBg
        : MonitoringConstants.comparisonCaptionInfectedBg;
    final captionText =
        '${diagnosis.diseaseName} ${diagnosis.confidencePercentage}%';

    return ClipRRect(
      borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
      child: SizedBox(
        height: MonitoringConstants.comparisonPhotoHeight,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Foto atau Placeholder
            _buildPhotoImage(diagnosis.photoPath),

            // Overlay tipis gelap di bawah agar pil caption kontras
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.45, 1.0],
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                  ),
                ),
              ),
            ),

            // Chip Pojok Kiri Atas (Tanggal / Tanggal + Tren)
            Positioned(
              left: 10.0,
              top: 10.0,
              right: 10.0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                  decoration: BoxDecoration(
                    color: topChipBg,
                    borderRadius: BorderRadius.circular(
                      MonitoringConstants.comparisonDateChipRadius,
                    ),
                  ),
                  child: Text(
                    topChipLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10.0,
                      fontWeight: FontWeight.w700,
                      color: topChipTextColor,
                    ),
                  ),
                ),
              ),
            ),

            // Pil Bawah: "{nama penyakit} {confidence}%" (merah terinfeksi, hijau sehat)
            Positioned(
              left: 10.0,
              right: 10.0,
              bottom: 10.0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
                  decoration: BoxDecoration(
                    color: captionBg,
                    borderRadius: BorderRadius.circular(
                      MonitoringConstants.comparisonCaptionRadius,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(0, 38, 0, 0.25),
                        offset: Offset(0, 4),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Text(
                    captionText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textWhite,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoImage(String? photoPath) {
    if (photoPath == null || photoPath.isEmpty) {
      return _buildPhotoPlaceholder();
    }

    if (photoPath.startsWith('assets/')) {
      return Image.asset(
        photoPath,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _buildPhotoPlaceholder(),
      );
    }

    if (kIsWeb) {
      return _buildPhotoPlaceholder();
    }

    return Image.file(
      File(photoPath),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => _buildPhotoPlaceholder(),
    );
  }

  Widget _buildPhotoPlaceholder() {
    return Container(
      color: MonitoringConstants.comparisonPhotoPlaceholderBg,
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_rounded,
        size: 46.0,
        color: MonitoringConstants.comparisonPhotoPlaceholderIcon,
      ),
    );
  }

  /// Kartu "Analisis Perubahan Kondisi" (tanpa tingkat keparahan, luas infeksi, atau efektivitas).
  Widget _buildAnalysisCard(ComparisonResult result) {
    final olderDiag = result.older.diagnosis;
    final newerDiag = result.newer.diagnosis;
    final trendBadge = _trendChipColors(result.trend);

    final olderConditionText = result.olderHealthy ? 'Sehat' : 'Terinfeksi';
    final newerConditionText = result.newerHealthy ? 'Sehat' : 'Terinfeksi';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.p16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Analisis Perubahan Kondisi',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: AppSizes.p14),

          // 1. Diagnosis: "{penyakit A} -> {penyakit B}"
          _buildArrowRow(
            label: 'Diagnosis',
            fromText: olderDiag.diseaseName,
            toText: newerDiag.diseaseName,
            fromColor: Colors.black,
            toColor: Colors.black,
          ),

          const SizedBox(height: AppSizes.p10),

          // 2. Confidence: "{a}% -> {b}%"
          _buildArrowRow(
            label: 'Confidence',
            fromText: '${olderDiag.confidencePercentage}%',
            toText: '${newerDiag.confidencePercentage}%',
            fromColor: Colors.black,
            toColor: Colors.black,
          ),

          const SizedBox(height: AppSizes.p10),

          // 3. Kondisi: "Terinfeksi -> Sehat" (warna mengikuti tren)
          _buildArrowRow(
            label: 'Kondisi',
            fromText: olderConditionText,
            toText: newerConditionText,
            fromColor: MonitoringConstants.plantLabelColor,
            toColor: trendBadge.textColor,
          ),

          const SizedBox(height: AppSizes.p10),

          // 4. Perubahan: chip tren
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(
                width: 112.0,
                child: Text(
                  'Perubahan',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.0,
                    fontWeight: FontWeight.w400,
                    color: MonitoringConstants.plantLabelColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.p8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5.0),
                decoration: BoxDecoration(
                  color: trendBadge.bg,
                  borderRadius: BorderRadius.circular(11.0),
                ),
                child: Text(
                  trendBadge.label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: trendBadge.textColor,
                  ),
                ),
              ),
            ],
          ),

          // 5. Tindakan setelah Titik A (hanya jika tidak null/kosong)
          if (result.treatmentAfterOlder != null) ...[
            const SizedBox(height: AppSizes.p10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(
                  width: 112.0,
                  child: Text(
                    'Tindakan setelah Titik A',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w400,
                      color: MonitoringConstants.plantLabelColor,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.p8),
                Expanded(
                  child: Text(
                    result.treatmentAfterOlder!,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color: MonitoringConstants.navActiveMonitor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildArrowRow({
    required String label,
    required String fromText,
    required String toText,
    required Color fromColor,
    required Color toColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 112.0,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.0,
              fontWeight: FontWeight.w400,
              color: MonitoringConstants.plantLabelColor,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.p8),
        Expanded(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4.0,
            runSpacing: 2.0,
            children: [
              Text(
                fromText,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: fromColor,
                ),
              ),
              Icon(
                Icons.arrow_forward_rounded,
                size: 14.0,
                color: toColor,
              ),
              Text(
                toText,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: toColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Tampilan Validasi untuk notEnoughData, notSamePlant, missingDiagnosis.
  Widget _buildValidationSection() {
    VoidCallback? action;

    switch (_status) {
      case ComparisonStatus.notEnoughData:
        action = () {
          if (widget.onNavigateToScan != null) {
            widget.onNavigateToScan!(widget.plantId);
          } else if (widget.showDebugControls) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('[DEBUG ONLY] Pindai tanaman ${widget.plantId}'),
              ),
            );
          }
        };
        break;

      case ComparisonStatus.notSamePlant:
        action = _resetToDefaultPair;
        break;

      case ComparisonStatus.missingDiagnosis:
        action = () {
          final targetScanId = _missingScanId ?? '';
          if (widget.onOpenExamination != null) {
            widget.onOpenExamination!(targetScanId);
          } else if (widget.showDebugControls) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('[DEBUG ONLY] Lihat pemeriksaan $targetScanId'),
              ),
            );
          }
        };
        break;

      case ComparisonStatus.sameExam:
      case ComparisonStatus.ready:
        action = _resetToDefaultPair;
        break;
    }

    return ComparisonValidationView(
      status: _status,
      plantName: _plantName,
      hasZeroHistory: _entries.isEmpty,
      missingDiagnosisDate: _missingScanDate,
      onActionPressed: action,
    );
  }

  /// Area tombol Simpan tepat di atas bottom nav tanpa menabrak tonjolan lingkaran Pindai.
  Widget _buildSaveBottomBar() {
    return Container(
      width: double.infinity,
      color: MonitoringConstants.screenBackground,
      padding: const EdgeInsets.only(
        left: AppSizes.p24,
        right: AppSizes.p24,
        top: AppSizes.p8,
        bottom: MonitoringConstants.selectionBarBottomPadding,
      ),
      child: MonitoringGradientButton(
        label: 'Simpan ke Rekap Perkembangan',
        trailingIcon: Icons.arrow_forward_rounded,
        onPressed: _handleSaveToRecap,
      ),
    );
  }

  _TrendVisual _trendChipColors(ProgressTrend trend) {
    switch (trend) {
      case ProgressTrend.improved:
        return const _TrendVisual(
          label: 'Membaik',
          bg: MonitoringConstants.trendImprovedBg,
          textColor: MonitoringConstants.trendImprovedText,
        );
      case ProgressTrend.worsened:
        return const _TrendVisual(
          label: 'Memburuk',
          bg: MonitoringConstants.trendWorsenedBg,
          textColor: MonitoringConstants.trendWorsenedText,
        );
      case ProgressTrend.same:
        return const _TrendVisual(
          label: 'Tetap',
          bg: MonitoringConstants.trendSameBg,
          textColor: MonitoringConstants.trendSameText,
        );
    }
  }
}

class _TrendVisual {
  final String label;
  final Color bg;
  final Color textColor;

  const _TrendVisual({
    required this.label,
    required this.bg,
    required this.textColor,
  });
}
