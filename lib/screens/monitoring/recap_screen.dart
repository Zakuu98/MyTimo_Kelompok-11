import 'package:flutter/material.dart';
import '../../services/recap_pdf_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import 'models/monitoring_record_models.dart';
import 'models/plant_summary.dart';
import 'models/progress_trend.dart';
import 'models/timeline_models.dart';
import 'monitoring_constants.dart';
import 'monitoring_record_form_screen.dart';
import 'record_detail_screen.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'repositories/monitoring_record_repository_interface.dart';
import 'repositories/plant_repository_interface.dart';
import 'widgets/delete_record_dialog.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_date_helper.dart';
import 'widgets/monitoring_sub_header.dart';

enum _RecordMenuAction { viewDetail, editRecord, deleteRecord }

/// Halaman 31_Rekap_Perkembangan:
/// Menampilkan kartu ringkasan evaluasi perkembangan tanaman, daftar catatan Monitoring Record
/// milik Anggota 4 beserta menu aksi (Lihat Detail, Edit, Hapus), dialog konfirmasi hapus,
/// serta tombol Cetak Laporan Perkembangan (PDF).
class RecapScreen extends StatefulWidget {
  final String plantId;
  final PlantRepositoryInterface plantRepository;
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final MonitoringRecordRepositoryInterface? recordRepository;
  final bool showDebugControls;

  /// Callback navigasi ke form Tambah Record, Edit Record, Detail Record, dan Cetak PDF.
  /// Form & detail halaman berikutnya akan memanggil kembali data terbaru melalui `_reload()`.
  final Future<void> Function(String plantId)? onAddRecord;
  final Future<void> Function(MonitoringRecord record)? onEditRecord;
  final Future<void> Function(MonitoringRecord record)? onOpenRecordDetail;
  final void Function(String plantId)? onPrintReport;

  const RecapScreen({
    super.key,
    required this.plantId,
    this.plantRepository = const MockPlantRepository(initialCount: 4),
    this.diagnosisRepository,
    this.recordRepository,
    this.showDebugControls = false,
    this.onAddRecord,
    this.onEditRecord,
    this.onOpenRecordDetail,
    this.onPrintReport,
  });

  @override
  State<RecapScreen> createState() => RecapScreenState();
}

class RecapScreenState extends State<RecapScreen> {
  late final DiagnosisRepositoryInterface _defaultDiagnosisRepo;

  DiagnosisRepositoryInterface get _effectiveDiagnosisRepo =>
      widget.diagnosisRepository ?? _defaultDiagnosisRepo;

  MonitoringRecordRepositoryInterface get _effectiveRecordRepo =>
      widget.recordRepository ?? InMemoryMonitoringRecordRepository.shared;

  bool _isLoading = true;
  PlantSummary? _plant;
  ProgressSummary _summary = buildProgressSummary(const []);
  List<MonitoringRecord> _records = [];

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _defaultDiagnosisRepo = MockDiagnosisRepository();
    _reload();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Memuat ulang ringkasan diagnosis dan daftar record monitoring.
  /// Disiapkan untuk dipanggil ulang setelah kembali dari halaman form tambah/edit atau detail.
  Future<void> _reload() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      final plants = await widget.plantRepository.getPlantSummaries();
      PlantSummary? matchedPlant;
      for (final p in plants) {
        if (p.id == widget.plantId) {
          matchedPlant = p;
          break;
        }
      }

      final history =
          await _effectiveDiagnosisRepo.getDiagnosisHistory(widget.plantId);
      final records = await _effectiveRecordRepo.getRecords(widget.plantId);

      _plant = matchedPlant;
      _summary = buildProgressSummary(history);
      _records = records;
    } catch (_) {
      _summary = buildProgressSummary(const []);
      _records = [];
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleAddRecord() async {
    if (widget.onAddRecord != null) {
      await widget.onAddRecord!(widget.plantId);
      await _reload();
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MonitoringRecordFormScreen(
          plantId: widget.plantId,
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          recordRepository: _effectiveRecordRepo,
        ),
      ),
    );

    if (!mounted) return;
    if (saved == true) {
      await _reload();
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

  Future<void> _handleEditRecord(MonitoringRecord record) async {
    if (widget.onEditRecord != null) {
      await widget.onEditRecord!(record);
      await _reload();
      return;
    }

    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => MonitoringRecordFormScreen(
          plantId: widget.plantId,
          recordId: record.id,
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          recordRepository: _effectiveRecordRepo,
        ),
      ),
    );

    if (!mounted) return;
    if (saved == true) {
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Perubahan disimpan'),
            backgroundColor: MonitoringConstants.primaryActionGreen,
          ),
        );
      }
    }
  }

  Future<void> _handleOpenRecordDetail(MonitoringRecord record) async {
    if (widget.onOpenRecordDetail != null) {
      await widget.onOpenRecordDetail!(record);
      await _reload();
      return;
    }

    final deleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          recordId: record.id,
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          recordRepository: _effectiveRecordRepo,
          showDebugControls: widget.showDebugControls,
          onEditRecord: widget.onEditRecord,
        ),
      ),
    );

    if (!mounted) return;
    await _reload();

    if (deleted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Record monitoring dihapus'),
          backgroundColor: MonitoringConstants.primaryActionGreen,
        ),
      );
    }
  }

  Future<void> _handlePrintReport() async {
    if (widget.onPrintReport != null) {
      widget.onPrintReport!(widget.plantId);
      return;
    }

    final plantName = _plant?.name ?? 'Tanaman';
    final ageHst = calculateAgeInHst(_plant?.plantedDate);

    try {
      final saved = await RecapPdfService.generateAndSavePdf(
        plantName: plantName,
        ageHst: ageHst,
        summary: _summary,
        records: _records,
      );
      if (!mounted) return;
      _showPdfReadySheet(saved);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal membuat laporan PDF: $e'),
          backgroundColor: AppColors.statusRed,
        ),
      );
    }
  }

  void _showPdfReadySheet(RecapPdfSaveResult result) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEAF9E7),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: AppColors.primaryGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Laporan PDF Tersimpan',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Lokasi: ${result.displayLocation}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          final ok = await RecapPdfService.sharePdf(result);
                          if (!ok && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Tidak ada aplikasi pembagi PDF yang tersedia',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: const Text('Bagikan PDF'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryGreen,
                          side: const BorderSide(color: AppColors.primaryGreen),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Navigator.pop(sheetCtx);
                          final ok = await RecapPdfService.openPdf(result);
                          if (!ok && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Tidak ditemukan aplikasi pembuka PDF di perangkat',
                                ),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 18),
                        label: const Text('Buka PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDeleteRecord(MonitoringRecord record) async {
    final deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => DeleteRecordDialog(
        record: record,
        onConfirmDelete: () => _effectiveRecordRepo.deleteRecord(record.id),
      ),
    );

    if (deleted == true && mounted) {
      await _reload();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Record monitoring dihapus'),
            backgroundColor: MonitoringConstants.primaryActionGreen,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MonitoringConstants.screenBackground,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            MonitoringSubHeader(
              title: 'Rekap Perkembangan',
              onBackTap: () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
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
                      // 1. Kartu Hijau Ringkasan Evaluasi Perkembangan
                      _buildProgressSummaryBanner(),

                      const SizedBox(height: AppSizes.p20),

                      // 2. Baris Judul "Daftar Record Monitoring" & Tombol "+ Tambah Record"
                      _buildRecordSectionHeader(),

                      const SizedBox(height: AppSizes.p12),

                      // 3. Kartu Daftar Record atau State Kosong
                      if (_records.isEmpty) ...[
                        _buildEmptyRecordsState(),
                        if (_summary.totalExaminations > 0) ...[
                          const SizedBox(height: AppSizes.p16),
                          _buildPrintPdfButton(),
                        ],
                      ] else ...[
                        _buildRecordsCard(),
                        const SizedBox(height: AppSizes.p16),
                        _buildPrintPdfButton(),
                      ],
                    ],

                    // Padding bawah agar tombol PDF tidak tertutup bottom nav dan tonjolan Pindai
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
      bottomNavigationBar: const MonitoringBottomNavBar(activeIndex: 4),
    );
  }

  /// Kartu hijau ringkasan evaluasi perkembangan (mengikuti gaya Figma dengan label tervalidasi).
  Widget _buildProgressSummaryBanner() {
    final plantName = _plant?.name ?? 'Tanaman';
    final ageHst = calculateAgeInHst(_plant?.plantedDate);
    final headerName = ageHst != null ? '$plantName ($ageHst HST)' : plantName;

    final overallTrend = _summary.overallTrend;

    return ClipRRect(
      borderRadius: BorderRadius.circular(MonitoringConstants.recapBannerRadius),
      child: Container(
        decoration: const BoxDecoration(
          gradient: MonitoringConstants.statusCardGradient,
          boxShadow: MonitoringConstants.statusCardShadow,
        ),
        child: Stack(
          children: [
            // Dekorasi lingkaran transparan lembut di pojok kanan atas
            Positioned(
              right: -30.0,
              top: -28.0,
              child: Container(
                width: 170.0,
                height: 170.0,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(AppSizes.p20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Baris Label + Chip Tren (disembunyikan bila < 2 pemeriksaan)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          'REKAP EVALUASI PERKEMBANGAN',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 11.0,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                      if (overallTrend != null) ...[
                        const SizedBox(width: AppSizes.p8),
                        _buildOverallTrendChip(overallTrend),
                      ],
                    ],
                  ),

                  const SizedBox(height: AppSizes.p6),

                  // Nama tanaman & HST (bila ada)
                  Text(
                    headerName,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 17.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textWhite,
                    ),
                  ),

                  const SizedBox(height: AppSizes.p12),

                  Divider(
                    height: 1.0,
                    thickness: 0.5,
                    color: Colors.white.withValues(alpha: 0.65),
                  ),

                  const SizedBox(height: AppSizes.p12),

                  // Grid 2x2 Evaluasi Diagnosis (atau keterangan bila belum ada pemeriksaan)
                  if (_summary.totalExaminations == 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSizes.p8),
                      child: Text(
                        'Belum ada pemeriksaan',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.0,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.90),
                        ),
                      ),
                    )
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildSummaryMetric(
                            label: 'Kondisi awal',
                            value: _summary.initialCondition ?? '-',
                          ),
                        ),
                        const SizedBox(width: AppSizes.p12),
                        Expanded(
                          child: _buildSummaryMetric(
                            label: 'Kondisi terakhir',
                            value: _summary.latestCondition ?? '-',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.p12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildSummaryMetric(
                            label: 'Penyakit terdeteksi',
                            value: _summary.detectedDiseases.isEmpty
                                ? 'Tidak ada'
                                : _summary.detectedDiseases.join(', '),
                          ),
                        ),
                        const SizedBox(width: AppSizes.p12),
                        Expanded(
                          child: _buildSummaryMetric(
                            label: 'Total pemeriksaan',
                            value: '${_summary.totalExaminations} kali',
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallTrendChip(ProgressTrend trend) {
    final String label;
    final Color bg;
    final Color textColor;

    switch (trend) {
      case ProgressTrend.improved:
        label = 'MEMBAIK';
        bg = MonitoringConstants.trendImprovedBg;
        textColor = MonitoringConstants.trendImprovedText;
        break;
      case ProgressTrend.worsened:
        label = 'MEMBURUK';
        bg = MonitoringConstants.trendWorsenedBg;
        textColor = MonitoringConstants.trendWorsenedText;
        break;
      case ProgressTrend.same:
        label = 'TETAP';
        bg = MonitoringConstants.trendSameBg;
        textColor = MonitoringConstants.trendSameText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11.0),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildSummaryMetric({
    required String label,
    required String value,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.0,
            fontWeight: FontWeight.w400,
            color: Colors.white.withValues(alpha: 0.88),
          ),
        ),
        const SizedBox(height: 3.0),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.0,
            fontWeight: FontWeight.w700,
            height: 1.3,
            color: Colors.white.withValues(alpha: 0.96),
          ),
        ),
      ],
    );
  }

  /// Baris judul "Daftar Record Monitoring" & tombol pil "+ Tambah Record".
  Widget _buildRecordSectionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Expanded(
          child: Text(
            'Daftar Record Monitoring',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.p8),
        _buildAddRecordPillButton(),
      ],
    );
  }

  Widget _buildAddRecordPillButton() {
    final radius = BorderRadius.circular(MonitoringConstants.recapAddButtonRadius);
    return Container(
      height: MonitoringConstants.recapAddButtonHeight,
      decoration: BoxDecoration(
        gradient: MonitoringConstants.filterChipActiveGradient,
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: _handleAddRecord,
          borderRadius: radius,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.0),
            child: Center(
              child: Text(
                '+ Tambah Record',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textWhite,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Kartu putih berisi baris-baris Monitoring Record.
  Widget _buildRecordsCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < _records.length; i++) ...[
            _buildRecordRow(_records[i]),
            if (i < _records.length - 1)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSizes.p16),
                child: Divider(
                  height: 1.0,
                  thickness: 1.0,
                  color: MonitoringConstants.recapRowDividerColor,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildRecordRow(MonitoringRecord record) {
    final dateStr = MonitoringDateHelper.formatShortDate(record.date);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _handleOpenRecordDetail(record),
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.p16,
            AppSizes.p12,
            AppSizes.p8,
            AppSizes.p12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Tanggal bold
              Text(
                dateStr,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),

              const SizedBox(width: AppSizes.p10),

              // Catatan abu-abu (satu baris, ellipsis)
              Expanded(
                child: Text(
                  record.note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.0,
                    fontWeight: FontWeight.w400,
                    color: MonitoringConstants.plantLabelColor,
                  ),
                ),
              ),

              const SizedBox(width: AppSizes.p8),

              // Chip status record (Membaik, Memburuk, Tetap)
              _buildRecordStatusChip(record.status),

              const SizedBox(width: 2.0),

              // Menu aksi titik tiga (>= 40px tap target, Semantics 'Aksi record')
              Semantics(
                label: 'Aksi record',
                button: true,
                child: PopupMenuButton<_RecordMenuAction>(
                  tooltip: 'Aksi record',
                  position: PopupMenuPosition.under,
                  color: AppColors.surface,
                  elevation: 6.0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      MonitoringConstants.recapMenuRadius,
                    ),
                  ),
                  onSelected: (action) {
                    switch (action) {
                      case _RecordMenuAction.viewDetail:
                        _handleOpenRecordDetail(record);
                        break;
                      case _RecordMenuAction.editRecord:
                        _handleEditRecord(record);
                        break;
                      case _RecordMenuAction.deleteRecord:
                        _confirmDeleteRecord(record);
                        break;
                    }
                  },
                  itemBuilder: (ctx) => [
                    const PopupMenuItem<_RecordMenuAction>(
                      value: _RecordMenuAction.viewDetail,
                      child: Text(
                        'Lihat Detail',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const PopupMenuDivider(height: 1),
                    const PopupMenuItem<_RecordMenuAction>(
                      value: _RecordMenuAction.editRecord,
                      child: Text(
                        'Edit Record',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    const PopupMenuDivider(height: 1),
                    const PopupMenuItem<_RecordMenuAction>(
                      value: _RecordMenuAction.deleteRecord,
                      child: Text(
                        'Hapus Record',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: MonitoringConstants.cancelButtonRed,
                        ),
                      ),
                    ),
                  ],
                  child: const SizedBox(
                    width: MonitoringConstants.recapActionTapSize,
                    height: MonitoringConstants.recapActionTapSize,
                    child: Center(
                      child: Icon(
                        Icons.more_vert_rounded,
                        size: 20.0,
                        color: Color(0xFF1A2B1A),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecordStatusChip(RecordStatus status) {
    final Color bg;
    final Color textColor;

    switch (status) {
      case RecordStatus.improved:
        bg = MonitoringConstants.trendImprovedBg;
        textColor = MonitoringConstants.trendImprovedText;
        break;
      case RecordStatus.worsened:
        bg = MonitoringConstants.trendWorsenedBg;
        textColor = MonitoringConstants.trendWorsenedText;
        break;
      case RecordStatus.same:
        bg = MonitoringConstants.trendSameBg;
        textColor = MonitoringConstants.trendSameText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(11.0),
      ),
      child: Text(
        status.label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 10.0,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  /// Tombol hijau muda "Cetak Laporan Perkembangan (PDF)".
  Widget _buildPrintPdfButton() {
    final radius = BorderRadius.circular(MonitoringConstants.recapPrintButtonRadius);

    return Container(
      height: MonitoringConstants.recapPrintButtonHeight,
      decoration: BoxDecoration(
        color: MonitoringConstants.recapPrintButtonBg,
        borderRadius: radius,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: _handlePrintReport,
          borderRadius: radius,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: AppSizes.p16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.print_outlined,
                  size: 18.0,
                  color: MonitoringConstants.recapPrintButtonText,
                ),
                SizedBox(width: AppSizes.p8),
                Flexible(
                  child: Text(
                    'Cetak Laporan Perkembangan (PDF)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: MonitoringConstants.recapPrintButtonText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// State kosong bila tanaman belum memiliki record monitoring (0 record).
  Widget _buildEmptyRecordsState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSizes.p24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        border: Border.all(color: MonitoringConstants.emptyCardBorder),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.assignment_outlined,
            size: 48.0,
            color: MonitoringConstants.primaryActionGreen,
          ),
          const SizedBox(height: AppSizes.p12),
          const Text(
            'Belum ada record monitoring',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: MonitoringConstants.emptyTitleColor,
            ),
          ),
          const SizedBox(height: AppSizes.p6),
          const Text(
            'Catat perkembangan tanaman setelah pemeriksaan atau penanganan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.0,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.p16),
          _buildAddRecordPillButton(),
        ],
      ),
    );
  }
}
