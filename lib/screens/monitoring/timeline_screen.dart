import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import 'comparison_screen.dart';
import 'models/plant_summary.dart';
import 'models/progress_trend.dart';
import 'models/timeline_models.dart';
import 'monitoring_constants.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'repositories/plant_repository_interface.dart';
import 'repositories/treatment_repository_interface.dart';
import 'widgets/examination_detail_dialog.dart';
import 'widgets/monitored_plant_card.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_date_helper.dart';
import 'widgets/monitoring_gradient_button.dart';
import 'widgets/monitoring_sub_header.dart';

class TimelineScreen extends StatefulWidget {
  final String plantId;
  final PlantRepositoryInterface plantRepository;
  final DiagnosisRepositoryInterface diagnosisRepository;
  final TreatmentRepositoryInterface treatmentRepository;
  final bool showDebugControls;

  final void Function(String plantId)? onNavigateToScan;
  final void Function(String scanId)? onOpenExamination;
  final void Function(String plantId, String olderScanId, String newerScanId)? onOpenComparison;

  const TimelineScreen({
    super.key,
    required this.plantId,
    this.plantRepository = const MockPlantRepository(initialCount: 3),
    required this.diagnosisRepository,
    this.treatmentRepository = const MockTreatmentRepository(),
    this.showDebugControls = false,
    this.onNavigateToScan,
    this.onOpenExamination,
    this.onOpenComparison,
  });

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  bool _isLoading = true;
  List<PlantSummary> _plants = [];
  PlantSummary? _selectedPlant;
  bool _isDropdownOpen = false;

  TimelinePeriod _selectedPeriod = TimelinePeriod.all;
  List<TimelineEntry> _allEntries = [];

  bool _isSelectionMode = false;
  final Set<String> _selectedScanIds = {};

  final ScrollController _scrollController = ScrollController();

  List<TimelineEntry> get _filteredEntries =>
      filterEntriesByPeriod(_allEntries, _selectedPeriod);

  @override
  void initState() {
    super.initState();
    _loadTimelineData(targetPlantId: widget.plantId);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadTimelineData({required String targetPlantId}) async {
    setState(() => _isLoading = true);

    try {
      final plants = await widget.plantRepository.getPlantSummaries();
      _plants = plants;

      if (_plants.isNotEmpty) {
        _selectedPlant = _plants.firstWhere(
          (p) => p.id == targetPlantId,
          orElse: () => _plants.first,
        );
      } else {
        _selectedPlant = null;
      }

      if (_selectedPlant != null) {
        final rawHistory =
            await widget.diagnosisRepository.getDiagnosisHistory(_selectedPlant!.id);

        final treatmentsMap = <String, String?>{};
        for (final diag in rawHistory) {
          final treat =
              await widget.treatmentRepository.getTreatmentSummaryForScan(diag.scanId);
          treatmentsMap[diag.scanId] = treat;
        }

        _allEntries = buildTimelineEntries(
          rawHistory,
          scanTreatments: treatmentsMap,
        );
      } else {
        _allEntries = [];
      }
    } catch (_) {
      _allEntries = [];
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handlePlantSelected(PlantSummary plant) {
    setState(() {
      _selectedPlant = plant;
      _isDropdownOpen = false;
      _selectedPeriod = TimelinePeriod.month;
      _isSelectionMode = false;
      _selectedScanIds.clear();
    });
    _loadTimelineData(targetPlantId: plant.id);
  }

  void _toggleSelection(String scanId) {
    setState(() {
      if (_selectedScanIds.contains(scanId)) {
        _selectedScanIds.remove(scanId);
      } else {
        if (_selectedScanIds.length >= 2) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Pilih tepat 2 pemeriksaan'),
              duration: Duration(seconds: 2),
            ),
          );
        } else {
          _selectedScanIds.add(scanId);
        }
      }
    });
  }

  void _executeComparison() {
    if (_selectedScanIds.length != 2) return;

    final selectedList = _allEntries
        .where((entry) => _selectedScanIds.contains(entry.diagnosis.scanId))
        .toList();

    if (selectedList.length < 2) return;

    final d1 = selectedList[0].diagnosis;
    final d2 = selectedList[1].diagnosis;
    final older = d1.date.isBefore(d2.date) ? d1 : d2;
    final newer = d1.date.isBefore(d2.date) ? d2 : d1;

    final plantId = _selectedPlant?.id ?? widget.plantId;

    if (widget.onOpenComparison != null) {
      widget.onOpenComparison!(plantId, older.scanId, newer.scanId);
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ComparisonScreen(
            plantId: plantId,
            initialOlderScanId: older.scanId,
            initialNewerScanId: newer.scanId,
            plantRepository: widget.plantRepository,
            diagnosisRepository: widget.diagnosisRepository,
            treatmentRepository: widget.treatmentRepository,
            showDebugControls: widget.showDebugControls,
            onNavigateToScan: widget.onNavigateToScan,
            onOpenExamination: widget.onOpenExamination,
          ),
        ),
      );
    }
  }

  void _openExaminationDetail(TimelineEntry entry) {
    final plantId = _selectedPlant?.id ?? widget.plantId;
    showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (_) => ExaminationDetailDialog(
        entry: entry,
        plantId: plantId,
        totalHistory: _allEntries.length,
        onOpenComparison: widget.onOpenComparison,
        onEnterSelectionModeWithEntry: _enterSelectionModeWithScan,
        showDebugControls: widget.showDebugControls,
        plantRepository: widget.plantRepository,
        diagnosisRepository: widget.diagnosisRepository,
        treatmentRepository: widget.treatmentRepository,
        onNavigateToScan: widget.onNavigateToScan,
        onOpenExamination: widget.onOpenExamination,
      ),
    );
  }

  void _enterSelectionModeWithScan(String scanId) {
    setState(() {
      _isSelectionMode = true;
      _selectedScanIds
        ..clear()
        ..add(scanId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final plantAge = calculateAgeInHst(_selectedPlant?.plantedDate);
    final ageText = plantAge != null ? ' (Umur $plantAge HST)' : '';
    final plantDisplayName = '${_selectedPlant?.name ?? 'Tanaman'}$ageText';

    return Scaffold(
      backgroundColor: MonitoringConstants.screenBackground,
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            Column(
              children: [
                MonitoringSubHeader(
                  title: 'Timeline Kondisi Tanaman',
                  onBackTap: () => Navigator.pop(context),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: _isDropdownOpen
                        ? const NeverScrollableScrollPhysics()
                        : const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildPlantSelectorCard(plantDisplayName),

                        const SizedBox(height: 16.0),

                        _buildPeriodFilterChips(),

                        const SizedBox(height: 16.0),

                        _buildInfoAndActionRow(),

                        const SizedBox(height: 16.0),

                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40.0),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: MonitoringConstants.primaryActionGreen,
                              ),
                            ),
                          )
                        else if (_allEntries.isEmpty)
                          _buildPlantEmptyState()
                        else if (_filteredEntries.isEmpty)
                          _buildPeriodEmptyState()
                        else
                          _buildTimelineList(),

                        SizedBox(
                          height: _isSelectionMode
                              ? MonitoringConstants.selectionBarHeight
                              : 40.0,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            if (_isSelectionMode)
              Positioned(
                left: 0.0,
                right: 0.0,
                bottom: 0.0,
                child: _buildSelectionBottomBar(),
              ),

            if (_isDropdownOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _isDropdownOpen = false),
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.40),
                  ),
                ),
              ),

            if (_isDropdownOpen && _selectedPlant != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 68.0 + 16.0 + 48.0 + 8.0,
                left: 24.0,
                right: 24.0,
                child: MonitoredPlantDropdownMenu(
                  plants: _plants,
                  selectedPlant: _selectedPlant!,
                  onPlantSelected: _handlePlantSelected,
                ),
              ),
          ],
        ),
      ),

      bottomNavigationBar: const MonitoringBottomNavBar(activeIndex: 4),
    );
  }

  Widget _buildPlantSelectorCard(String displayName) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() => _isDropdownOpen = !_isDropdownOpen);
          if (_isDropdownOpen &&
              _scrollController.hasClients &&
              _scrollController.offset > 0) {
            _scrollController.animateTo(
              0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        },
        borderRadius: BorderRadius.circular(24.0),
        child: Container(
          width: double.infinity,
          height: 48.0,
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24.0),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 38, 0, 0.09),
                offset: Offset(0, 4),
                blurRadius: 14,
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.eco_rounded,
                size: 20.0,
                color: MonitoringConstants.navActiveMonitor,
              ),

              const SizedBox(width: 10.0),

              Expanded(
                child: Text(
                  displayName,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              AnimatedRotation(
                turns: _isDropdownOpen ? 0.5 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20.0,
                  color: MonitoringConstants.plantLabelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodFilterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: TimelinePeriod.values.map((period) {
          final isActive = _selectedPeriod == period;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16.0),
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedPeriod = period;
                    if (_isSelectionMode) {
                      _isSelectionMode = false;
                      _selectedScanIds.clear();
                    }
                  });
                },
                borderRadius: BorderRadius.circular(16.0),
                child: Container(
                  height: 32.0,
                  padding: const EdgeInsets.symmetric(horizontal: 14.0),
                  decoration: BoxDecoration(
                    gradient: isActive ? MonitoringConstants.filterChipActiveGradient : null,
                    color: isActive ? null : Colors.white,
                    borderRadius: BorderRadius.circular(16.0),
                    boxShadow: isActive
                        ? null
                        : const [
                            BoxShadow(
                              color: Color.fromRGBO(0, 0, 0, 0.08),
                              offset: Offset(0, 1),
                              blurRadius: 5,
                            ),
                          ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    period.label,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12.0,
                      fontWeight: FontWeight.w700,
                      color: isActive ? Colors.white : const Color(0xFF7E7E7E),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInfoAndActionRow() {
    final canCompare = _allEntries.length >= 2;
    final count = _filteredEntries.length;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            _isSelectionMode
                ? '${_selectedScanIds.length} dipilih - lama = Titik A, baru = Titik B'
                : '$count Pemeriksaan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: _isSelectionMode ? 11.0 : 12.0,
              fontWeight: FontWeight.w700,
              color: _isSelectionMode ? MonitoringConstants.navActiveMonitor : const Color(0xFF7E7E7E),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        const SizedBox(width: 8.0),

        OutlinedButton(
          onPressed: !canCompare
              ? null
              : () {
                  setState(() {
                    _isSelectionMode = !_isSelectionMode;
                    _selectedScanIds.clear();
                  });
                },
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 32.0),
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            shape: _isSelectionMode
                ? const RoundedRectangleBorder(borderRadius: AppSizes.roundedFull)
                : RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
            side: BorderSide(
              color: !canCompare
                  ? const Color(0xFFD1D5DB)
                  : (_isSelectionMode
                      ? MonitoringConstants.cancelButtonRed
                      : MonitoringConstants.navActiveMonitor),
              width: 1.0,
            ),
            backgroundColor: _isSelectionMode ? AppColors.surface : Colors.white,
            foregroundColor: !canCompare
                ? const Color(0xFF9E9E9E)
                : (_isSelectionMode
                    ? MonitoringConstants.cancelButtonRed
                    : const Color(0xFF7E7E7E)),
          ),
          child: Text(
            _isSelectionMode ? 'Batal' : 'Pilih untuk Bandingkan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
              color: !canCompare
                  ? const Color(0xFF9E9E9E)
                  : (_isSelectionMode
                      ? MonitoringConstants.cancelButtonRed
                      : const Color(0xFF7E7E7E)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineList() {
    final entries = _filteredEntries;
    if (entries.isEmpty) return const SizedBox.shrink();

    final lastEntry = entries.last;
    final hasNote = lastEntry.note != null && lastEntry.note!.trim().isNotEmpty;
    final hasTreatment =
        lastEntry.treatmentSummary != null && lastEntry.treatmentSummary!.trim().isNotEmpty;

    double lineBottom = 12.0;
    if (hasNote) lineBottom += 18.0;
    if (hasTreatment) lineBottom += 20.0;

    return Stack(
      children: [
        Positioned(
          top: _isSelectionMode ? 25.0 : 24.0,
          bottom: lineBottom,
          left: 16.5,
          width: 3.0,
          child: Container(
            decoration: const BoxDecoration(
              gradient: MonitoringConstants.timelineLineGradient,
              borderRadius: BorderRadius.all(Radius.circular(1.5)),
            ),
          ),
        ),

        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (int i = 0; i < entries.length; i++)
              _buildTimelineItem(entries[i], isLast: i == entries.length - 1),
          ],
        ),
      ],
    );
  }

  Widget _buildTimelineItem(TimelineEntry entry, {required bool isLast}) {
    final isSelected = _selectedScanIds.contains(entry.diagnosis.scanId);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 36.0,
          child: Container(
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 14.0),
            child: _buildTimelineNode(entry, isSelected),
          ),
        ),

        const SizedBox(width: 8.0),

        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: isLast ? 0.0 : 16.0),
            child: _buildTimelineCard(entry, isSelected),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineNode(TimelineEntry entry, bool isSelected) {
    if (_isSelectionMode) {
      return GestureDetector(
        onTap: () => _toggleSelection(entry.diagnosis.scanId),
        child: Container(
          width: 22.0,
          height: 22.0,
          decoration: BoxDecoration(
            color: isSelected ? MonitoringConstants.primaryActionGreen : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: isSelected ? MonitoringConstants.primaryActionGreen : const Color(0xFF8E8E8E),
              width: 2.0,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 38, 0, 0.2),
                offset: Offset(0, 2),
                blurRadius: 6,
              ),
            ],
          ),
          child: isSelected
              ? const Icon(
                  Icons.check_rounded,
                  size: 14.0,
                  color: Colors.white,
                )
              : null,
        ),
      );
    }

    Color nodeColor;
    if (entry.isFirst) {
      nodeColor = MonitoringConstants.timelineNodeFirst;
    } else {
      switch (entry.trend) {
        case ProgressTrend.improved:
          nodeColor = MonitoringConstants.timelineNodeImproved;
          break;
        case ProgressTrend.worsened:
          nodeColor = MonitoringConstants.timelineNodeWorsened;
          break;
        case ProgressTrend.same:
        case null:
          nodeColor = MonitoringConstants.timelineNodeSame;
          break;
      }
    }

    return Container(
      width: 20.0,
      height: 20.0,
      decoration: BoxDecoration(
        color: nodeColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3.0),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 38, 0, 0.2),
            offset: Offset(0, 2),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineCard(TimelineEntry entry, bool isSelected) {
    final formattedDate =
        '${MonitoringDateHelper.formatDateWithTime(entry.diagnosis.date)} WIB';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(MonitoringConstants.timelineCardRadius),
      child: InkWell(
        onTap: () {
          if (_isSelectionMode) {
            _toggleSelection(entry.diagnosis.scanId);
          } else {
            _openExaminationDetail(entry);
          }
        },
        borderRadius: BorderRadius.circular(MonitoringConstants.timelineCardRadius),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(MonitoringConstants.timelineCardRadius),
            border: isSelected
                ? Border.all(color: MonitoringConstants.primaryActionGreen, width: 2.0)
                : null,
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(0, 38, 0, 0.09),
                offset: Offset(0, 4),
                blurRadius: 14,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      formattedDate,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.0,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF8E8E8E),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  _buildTrendStatusBadge(entry),
                ],
              ),

              const SizedBox(height: 8.0),

              Text(
                'Pemeriksaan ke-${entry.sequenceNumber}: ${entry.diagnosis.diseaseName} (${entry.diagnosis.confidencePercentage}%)',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                  height: 18.0 / 13.0,
                  color: Color(0xFF000000),
                ),
              ),

              if (entry.note != null && entry.note!.trim().isNotEmpty) ...[
                const SizedBox(height: 6.0),
                Text(
                  entry.note!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.0,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF8E8E8E),
                  ),
                ),
              ],

              if (entry.treatmentSummary != null && entry.treatmentSummary!.trim().isNotEmpty) ...[
                const SizedBox(height: 8.0),
                Text(
                  entry.treatmentSummary!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: MonitoringConstants.navActiveMonitor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrendStatusBadge(TimelineEntry entry) {
    String label;
    Color bg;
    Color textColor;

    if (entry.isFirst) {
      label = 'Pemeriksaan pertama';
      bg = const Color(0xFFECEFF1);
      textColor = const Color(0xFF455A64);
    } else {
      switch (entry.trend) {
        case ProgressTrend.improved:
          label = 'Membaik';
          bg = const Color(0xFFE8F5E9);
          textColor = const Color(0xFF2E7D32);
          break;
        case ProgressTrend.worsened:
          label = 'Memburuk';
          bg = const Color(0xFFFFEBEE);
          textColor = const Color(0xFFC62828);
          break;
        case ProgressTrend.same:
        case null:
          label = 'Tetap';
          bg = const Color(0xFFECEFF1);
          textColor = const Color(0xFF455A64);
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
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

  Widget _buildPlantEmptyState() {
    final plantId = _selectedPlant?.id ?? widget.plantId;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40.0),
        child: Column(
          children: [
            const Icon(
              Icons.crop_free_rounded,
              size: 56.0,
              color: MonitoringConstants.primaryActionGreen,
            ),
            const SizedBox(height: 16.0),
            const Text(
              'Belum ada pemeriksaan',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16.0,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 6.0),
            const Text(
              'Tanaman ini belum pernah diperiksa. Lakukan pemindaian untuk memulai timeline.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.0,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16.0),
            ElevatedButton(
              onPressed: () {
                if (widget.onNavigateToScan != null) {
                  widget.onNavigateToScan!(plantId);
                } else if (widget.showDebugControls) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('[DEBUG ONLY] Pindai tanaman $plantId')),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: MonitoringConstants.primaryActionGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
              ),
              child: const Text('Pindai Tanaman'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40.0),
        child: Column(
          children: [
            const Icon(
              Icons.calendar_today_rounded,
              size: 48.0,
              color: Color(0xFF8E8E8E),
            ),
            const SizedBox(height: 12.0),
            const Text(
              'Belum ada pemeriksaan pada periode ini',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: Color(0xFF111827),
              ),
            ),
            const SizedBox(height: 12.0),
            TextButton(
              onPressed: () {
                setState(() => _selectedPeriod = TimelinePeriod.all);
              },
              child: const Text(
                'Tampilkan Semua',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: MonitoringConstants.primaryActionGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectionBottomBar() {
    final count = _selectedScanIds.length;
    final isReady = count == 2;

    final String buttonLabel;
    if (isReady) {
      buttonLabel = 'Bandingkan 2 Pemeriksaan';
    } else if (count == 1) {
      buttonLabel = 'Pilih 1 Pemeriksaan Lagi';
    } else {
      buttonLabel = 'Pilih 2 Pemeriksaan';
    }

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
        label: buttonLabel,
        onPressed: isReady ? _executeComparison : null,
      ),
    );
  }
}
