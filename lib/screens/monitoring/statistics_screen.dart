import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import 'models/statistics_models.dart';
import 'monitoring_constants.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'widgets/date_range_picker_sheet.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_date_helper.dart';
import 'widgets/monitoring_sub_header.dart';
import 'widgets/trend_line_chart.dart';

/// Halaman 30_Statistik_Diagnosis:
/// Menampilkan statistik diagnosis kebun (seluruh tanaman milik pengguna)
/// pada rentang tanggal terpilih, tanpa ketergantungan package grafik eksternal.
class StatisticsScreen extends StatefulWidget {
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final bool showDebugControls;

  /// Penyedia waktu acuan saat ini (dapat disuntik di unit/widget test).
  final DateTime Function()? nowProvider;

  /// Filter tanaman spesifik (opsional). Jika diisi, statistik hanya menghitung tanaman tersebut.
  final String? plantId;
  final void Function(String plantId)? onNavigateToScan;
  final String defaultPlantIdForScan;

  const StatisticsScreen({
    super.key,
    this.plantId,
    this.diagnosisRepository,
    this.showDebugControls = false,
    this.nowProvider,
    this.onNavigateToScan,
    this.defaultPlantIdForScan = '',
  });

  @override
  State<StatisticsScreen> createState() => StatisticsScreenState();
}

class StatisticsScreenState extends State<StatisticsScreen> {
  late final DiagnosisRepositoryInterface _defaultDiagnosisRepo;

  DiagnosisRepositoryInterface get _effectiveDiagnosisRepo =>
      widget.diagnosisRepository ?? _defaultDiagnosisRepo;

  DateTime get _now => widget.nowProvider?.call() ?? DateTime.now();

  bool _isLoading = true;
  List<PlantDiagnosisEntry> _allEntries = [];
  late DateRange _selectedRange;
  late DiagnosisStatistics _stats;
  int? _selectedBucketIndex;

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _defaultDiagnosisRepo = MockDiagnosisRepository();
    _selectedRange = defaultStatisticsRange(_now);
    _stats = buildDiagnosisStatistics(const [], _selectedRange);
    _loadAllDiagnoses();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadAllDiagnoses() async {
    setState(() => _isLoading = true);

    try {
      final entries = await _effectiveDiagnosisRepo.getAllDiagnoses();
      final targetPlantId = widget.plantId?.trim();
      _allEntries = (targetPlantId != null && targetPlantId.isNotEmpty)
          ? entries.where((e) => e.plantId == targetPlantId).toList()
          : entries;
      _stats = buildDiagnosisStatistics(_allEntries, _selectedRange);
      _selectedBucketIndex = null;
    } catch (_) {
      _allEntries = [];
      _stats = buildDiagnosisStatistics(const [], _selectedRange);
      _selectedBucketIndex = null;
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Mengubah rentang tanggal terpilih lalu menghitung ulang [DiagnosisStatistics].
  /// Diekspos untuk widget test agar perubahan rentang dapat diuji tanpa picker sistem.
  @visibleForTesting
  void updateDateRange(DateRange newRange) {
    setState(() {
      _selectedRange = newRange;
      _stats = buildDiagnosisStatistics(_allEntries, _selectedRange);
      _selectedBucketIndex = null;
    });
  }

  bool get _isDefaultRange {
    final def = defaultStatisticsRange(_now);
    return _selectedRange == def;
  }

  void _resetToDefaultRange() {
    updateDateRange(defaultStatisticsRange(_now));
  }

  Future<void> _pickDateRange() async {
    final now = _now;
    DateTime? earliestEntryDate;
    if (_allEntries.isNotEmpty) {
      DateTime minEntryDate = _allEntries.first.diagnosis.date;
      for (final entry in _allEntries) {
        if (entry.diagnosis.date.isBefore(minEntryDate)) {
          minEntryDate = entry.diagnosis.date;
        }
      }
      earliestEntryDate = minEntryDate;
    }

    final picked = await showModalBottomSheet<DateRange>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DateRangePickerSheet(
        initialRange: _selectedRange,
        now: now,
        earliestDiagnosisDate: earliestEntryDate,
        daysWithData: daysWithData(_allEntries),
      ),
    );

    if (picked != null && mounted) {
      updateDateRange(picked);
    }
  }

  void _openDiseaseDetailSheet(DiseaseShare share) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.65,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.p24,
                AppSizes.p16,
                AppSizes.p24,
                AppSizes.p24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.0,
                      height: 4.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.p16),
                  Text(
                    'Detail ${share.label}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: AppSizes.p4),
                  Text(
                    '${share.count} pemeriksaan (${share.percent}%)',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSizes.p12),
                  const Divider(height: 1),
                  const SizedBox(height: AppSizes.p8),
                  if (share.entries.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.p24),
                      child: Center(
                        child: Text(
                          'Tidak ada data',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.0,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: share.entries.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final entry = share.entries[index];
                          final dateStr =
                              MonitoringDateHelper.formatShortDate(entry.diagnosis.date);
                          final conf = entry.diagnosis.confidencePercentage;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            child: Text(
                              '$dateStr - ${entry.plantName} - $conf%',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.0,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openBucketDetailSheet(TrendBucket bucket) {
    final startStr = MonitoringDateHelper.formatDayMonth(bucket.start);
    final endStr = MonitoringDateHelper.formatDayMonth(bucket.end);

    final List<String> changeParts = [
      if (bucket.improved > 0) '${bucket.improved} membaik',
      if (bucket.worsened > 0) '${bucket.worsened} memburuk',
      if (bucket.same > 0) '${bucket.same} tetap',
    ];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.0)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.65,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSizes.p24,
                AppSizes.p16,
                AppSizes.p24,
                AppSizes.p24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40.0,
                      height: 4.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSizes.p16),
                  Text(
                    'Detail $startStr - $endStr',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16.0,
                      fontWeight: FontWeight.w700,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: AppSizes.p4),
                  if (bucket.total == 0)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppSizes.p24),
                      child: Center(
                        child: Text(
                          'Belum ada pemeriksaan pada periode ini',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.0,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    Text(
                      '${bucket.total} pemeriksaan (${bucket.healthy} sehat, ${bucket.infected} terinfeksi)',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.0,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSizes.p4),
                    Text(
                      'Persentase sehat: ${bucket.healthyPercent}%',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12.0,
                        fontWeight: FontWeight.w700,
                        color: MonitoringConstants.navActiveMonitor,
                      ),
                    ),
                    if (changeParts.isNotEmpty) ...[
                      const SizedBox(height: AppSizes.p4),
                      Text(
                        changeParts.join(', '),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                          color: MonitoringConstants.navActiveMonitor,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSizes.p12),
                    const Divider(height: 1),
                    const SizedBox(height: AppSizes.p8),
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: bucket.entries.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, index) {
                          final entry = bucket.entries[index];
                          final dateStr =
                              MonitoringDateHelper.formatShortDate(entry.diagnosis.date);
                          final label =
                              diseaseDisplayLabel(entry.diagnosis.diseaseName);
                          final conf = entry.diagnosis.confidencePercentage;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10.0),
                            child: Text(
                              '$dateStr - ${entry.plantName} - $label ($conf%)',
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 13.0,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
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
              title: 'Statistik Diagnosis',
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
                    else if (_allEntries.isEmpty)
                      _buildAllEmptyState()
                    else ...[
                      _buildDateRangeCard(),
                      const SizedBox(height: AppSizes.p14),
                      if (_stats.total == 0)
                        _buildRangeEmptyState()
                      else ...[
                        _buildSummaryCardsRow(),
                        const SizedBox(height: AppSizes.p16),
                        _buildDistributionCard(),
                        const SizedBox(height: AppSizes.p16),
                        _buildWeeklyTrendCard(),
                      ],
                    ],

                    // Padding bawah agar kartu terakhir tidak tertutup bottom nav / tonjolan Pindai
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

  /// Kartu rentang tanggal di bagian atas.
  Widget _buildDateRangeCard() {
    final startLabel = MonitoringDateHelper.formatDayMonth(_selectedRange.start);
    final endLabel = MonitoringDateHelper.formatShortDate(_selectedRange.end);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(MonitoringConstants.statisticsDateCardRadius),
      child: InkWell(
        onTap: _pickDateRange,
        borderRadius: BorderRadius.circular(MonitoringConstants.statisticsDateCardRadius),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: MonitoringConstants.statisticsDateCardHeight,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MonitoringConstants.statisticsDateCardRadius),
            boxShadow: MonitoringConstants.featureCardShadow,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 20.0,
                color: MonitoringConstants.navActiveMonitor,
              ),
              const SizedBox(width: AppSizes.p10),
              Expanded(
                child: Text(
                  'Rentang: $startLabel - $endLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
              ),
              if (!_isDefaultRange) ...[
                TextButton(
                  onPressed: _resetToDefaultRange,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 28.0),
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.p8),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Reset',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
              TextButton(
                onPressed: _pickDateRange,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 28.0),
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.p8),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Ubah',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: MonitoringConstants.navActiveMonitor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Tiga kartu ringkasan: Total Scan, Daun Sehat, Terinfeksi.
  Widget _buildSummaryCardsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            label: 'Total Scan',
            value: '${_stats.total}',
            valueColor: Colors.black,
          ),
        ),
        const SizedBox(width: 9.0),
        Expanded(
          child: _buildSummaryCard(
            label: 'Daun Sehat',
            value: '${_stats.healthyCount} (${_stats.healthyPercent}%)',
            valueColor: MonitoringConstants.navActiveMonitor,
          ),
        ),
        const SizedBox(width: 9.0),
        Expanded(
          child: _buildSummaryCard(
            label: 'Terinfeksi',
            value: '${_stats.infectedCount} (${_stats.infectedPercent}%)',
            valueColor: MonitoringConstants.trendWorsenedText,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Container(
      constraints: const BoxConstraints(
        minHeight: MonitoringConstants.statisticsSummaryCardMinHeight,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.p12, vertical: AppSizes.p14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(MonitoringConstants.statisticsSummaryCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.0,
              fontWeight: FontWeight.w400,
              color: MonitoringConstants.plantLabelColor,
            ),
          ),
          const SizedBox(height: AppSizes.p8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 17.0,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Kartu "Distribusi Penyakit Tomat" dengan batang horizontal per DiseaseShare.
  Widget _buildDistributionCard() {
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
            'Distribusi Penyakit Tomat',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: AppSizes.p12),
          for (int i = 0; i < _stats.distribution.length; i++) ...[
            _buildDistributionRow(_stats.distribution[i]),
            if (i < _stats.distribution.length - 1)
              const SizedBox(height: AppSizes.p10),
          ],
        ],
      ),
    );
  }

  Widget _buildDistributionRow(DiseaseShare share) {
    final widthFactor = (share.percent.clamp(0, 100)) / 100.0;

    return InkWell(
      onTap: () => _openDiseaseDetailSheet(share),
      borderRadius: BorderRadius.circular(AppSizes.radiusS),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSizes.p4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    share.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w500,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: AppSizes.p8),
                Text(
                  '${share.percent}% (${share.count})',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: MonitoringConstants.plantLabelColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSizes.p6),
            Container(
              width: double.infinity,
              height: MonitoringConstants.statisticsBarTrackHeight,
              decoration: BoxDecoration(
                color: MonitoringConstants.emptyCardBorder,
                borderRadius: BorderRadius.circular(
                  MonitoringConstants.statisticsBarTrackRadius,
                ),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: widthFactor,
                child: Container(
                  height: MonitoringConstants.statisticsBarTrackHeight,
                  decoration: BoxDecoration(
                    gradient: share.isHealthy
                        ? MonitoringConstants.filterChipActiveGradient
                        : MonitoringConstants.statisticsInfectedBarGradient,
                    borderRadius: BorderRadius.circular(
                      MonitoringConstants.statisticsBarTrackRadius,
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

  /// Kartu "Tren Pemeriksaan Sehat per Minggu/Hari" dengan grafik garis berarea (CustomPainter).
  Widget _buildWeeklyTrendCard() {
    final buckets = _stats.buckets;
    final isDaily = _selectedRange.dayCount <= 14;
    final titleText = isDaily
        ? 'Tren Pemeriksaan Sehat per Hari'
        : 'Tren Pemeriksaan Sehat per Minggu';
    final captionText = trendCaption(buckets);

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
          Text(
            titleText,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.0,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 2.0),
          const Text(
            '% pemeriksaan yang terdeteksi sehat',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.0,
              fontWeight: FontWeight.w400,
              color: MonitoringConstants.plantLabelColor,
            ),
          ),
          const SizedBox(height: AppSizes.p14),

          // Grafik Garis Berarea (CustomPainter, tanpa package eksternal)
          TrendLineChart(
            buckets: buckets,
            selectedBucketIndex: _selectedBucketIndex,
            onBucketTap: (index, bucket) {
              setState(() => _selectedBucketIndex = index);
              _openBucketDetailSheet(bucket);
            },
          ),

          const SizedBox(height: AppSizes.p14),

          // Keterangan di bawah grafik yang dihitung dari data historis
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.p12, vertical: 10.0),
            decoration: BoxDecoration(
              color: MonitoringConstants.statisticsNoteBg,
              borderRadius: BorderRadius.circular(MonitoringConstants.statisticsNoteRadius),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1.0),
                  child: Icon(
                    Icons.trending_up_rounded,
                    size: 16.0,
                    color: MonitoringConstants.navActiveMonitor,
                  ),
                ),
                const SizedBox(width: AppSizes.p8),
                Expanded(
                  child: Text(
                    captionText,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                      color: MonitoringConstants.navActiveMonitor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// State kosong bila seluruh riwayat kebun = 0 pemeriksaan.
  Widget _buildAllEmptyState() {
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
            Icons.bar_chart_rounded,
            size: 52.0,
            color: MonitoringConstants.primaryActionGreen,
          ),
          const SizedBox(height: AppSizes.p12),
          const Text(
            'Belum ada data diagnosis',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: MonitoringConstants.emptyTitleColor,
            ),
          ),
          const SizedBox(height: AppSizes.p6),
          const Text(
            'Lakukan pemindaian tanaman terlebih dahulu untuk melihat statistik diagnosis kebun.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13.0,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSizes.p16),
          ElevatedButton(
            onPressed: () {
              if (widget.onNavigateToScan != null) {
                widget.onNavigateToScan!(widget.defaultPlantIdForScan);
              } else if (widget.showDebugControls) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('[DEBUG ONLY] Buka Pemindaian Tanaman')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MonitoringConstants.primaryActionGreen,
              foregroundColor: AppColors.textWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MonitoringConstants.comparisonActionRadius),
              ),
            ),
            child: const Text(
              'Pindai Tanaman',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  /// State kosong bila rentang tanggal terpilih menghasilkan total == 0.
  Widget _buildRangeEmptyState() {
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
            Icons.date_range_rounded,
            size: 48.0,
            color: MonitoringConstants.plantLabelColor,
          ),
          const SizedBox(height: AppSizes.p12),
          const Text(
            'Belum ada data diagnosis pada rentang ini',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: MonitoringConstants.emptyTitleColor,
            ),
          ),
          const SizedBox(height: AppSizes.p14),
          ElevatedButton(
            onPressed: _pickDateRange,
            style: ElevatedButton.styleFrom(
              backgroundColor: MonitoringConstants.primaryActionGreen,
              foregroundColor: AppColors.textWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(MonitoringConstants.comparisonActionRadius),
              ),
            ),
            child: const Text(
              'Ubah Rentang',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
