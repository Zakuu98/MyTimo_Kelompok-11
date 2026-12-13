import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/scan_history_model.dart';
import '../../providers/notification_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import '../../widgets/notification_center_sheet.dart';
import '../scan/scan_history_detail_screen.dart';
import 'models/diagnosis_summary.dart';
import 'models/monitoring_dashboard_condition.dart';
import 'models/plant_summary.dart';
import 'models/progress_trend.dart';
import 'monitoring_constants.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'repositories/monitoring_record_repository_interface.dart';
import 'repositories/plant_repository_interface.dart';
import 'repositories/scan_count_repository_interface.dart';
import 'repositories/treatment_repository_interface.dart';
import 'widgets/feature_card.dart';
import 'widgets/latest_examination_card.dart';
import 'widgets/monitored_plant_card.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_empty_state.dart';
import 'widgets/monitoring_header.dart';
import 'widgets/monitoring_no_examination_state.dart';
import 'widgets/progress_summary_card.dart';
import 'comparison_screen.dart';
import 'recap_screen.dart';
import 'statistics_screen.dart';
import 'timeline_screen.dart';

class MonitoringDashboardScreen extends StatefulWidget {
  final PlantRepositoryInterface plantRepository;
  final ScanCountRepositoryInterface scanCountRepository;
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final TreatmentRepositoryInterface treatmentRepository;
  final MonitoringRecordRepositoryInterface? recordRepository;
  final String? initialPlantId;
  final String? refreshSignal;
  final bool showBottomNav;
  final bool showDebugControls;

  final VoidCallback? onNavigateToAddPlant;
  final void Function(String plantId)? onNavigateToScan;
  final VoidCallback? onNavigateToNotifications;
  final void Function(String plantId)? onOpenTimeline;
  final void Function(String plantId)? onOpenComparison;
  final void Function(String plantId)? onOpenStatistics;
  final void Function(String plantId)? onOpenReport;
  final void Function(String scanId)? onOpenExamination;

  const MonitoringDashboardScreen({
    super.key,
    this.plantRepository = const MockPlantRepository(initialCount: 2),
    this.scanCountRepository = const MockScanCountRepository(defaultScanCount: 0),
    this.diagnosisRepository,
    this.treatmentRepository = const MockTreatmentRepository(),
    this.recordRepository,
    this.initialPlantId,
    this.refreshSignal,
    this.showBottomNav = true,
    this.showDebugControls = false,
    this.onNavigateToAddPlant,
    this.onNavigateToScan,
    this.onNavigateToNotifications,
    this.onOpenTimeline,
    this.onOpenComparison,
    this.onOpenStatistics,
    this.onOpenReport,
    this.onOpenExamination,
  });

  @override
  State<MonitoringDashboardScreen> createState() => _MonitoringDashboardScreenState();
}

class _MonitoringDashboardScreenState extends State<MonitoringDashboardScreen> {
  MonitoringDashboardCondition _currentCondition = MonitoringDashboardCondition.noPlant;
  bool _isLoading = true;
  int _plantCount = 0;
  List<PlantSummary> _plants = [];
  PlantSummary? _selectedPlant;
  bool _isDropdownOpen = false;
  bool _hasUnreadNotification = true;

  DiagnosisSummary? _latestDiagnosis;
  List<DiagnosisSummary> _recentDiagnoses = [];
  ProgressTrend? _progressTrend;
  String? _activeTreatment;
  late final DiagnosisRepositoryInterface _defaultDiagnosisRepo;
  final ScrollController _scrollController = ScrollController();

  DiagnosisRepositoryInterface get _effectiveDiagnosisRepo =>
      widget.diagnosisRepository ?? _defaultDiagnosisRepo;

  @override
  void initState() {
    super.initState();
    _defaultDiagnosisRepo = MockDiagnosisRepository();
    _loadDashboardData();
  }

  @override
  void didUpdateWidget(covariant MonitoringDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPlantId != oldWidget.initialPlantId &&
        widget.initialPlantId != null &&
        widget.initialPlantId!.isNotEmpty) {
      _selectedPlant = null;
      _isDropdownOpen = false;
      _loadDashboardData();
    } else if (widget.refreshSignal != oldWidget.refreshSignal) {
      _loadDashboardData();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _handleDropdownToggle() {
    setState(() {
      _isDropdownOpen = !_isDropdownOpen;
    });
    if (_isDropdownOpen && _scrollController.hasClients && _scrollController.offset > 0) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);

    try {
      final count = await widget.plantRepository.getPlantCount();
      final rawPlants = await widget.plantRepository.getPlantSummaries();

      _plantCount = count;

      if (_plantCount == 0 || rawPlants.isEmpty) {
        _currentCondition = resolveDashboardCondition(0, 0);
        _plants = [];
        _selectedPlant = null;
        _latestDiagnosis = null;
        _recentDiagnoses = [];
        _progressTrend = null;
        _activeTreatment = null;
      } else {
        final populatedPlants = <PlantSummary>[];
        for (final plant in rawPlants) {
          final scanCount = await widget.scanCountRepository.getScanCount(plant.id);
          populatedPlants.add(plant.copyWith(scanCount: scanCount));
        }

        _plants = populatedPlants;

        if (_selectedPlant != null) {
          _selectedPlant = _plants.firstWhere(
            (p) => p.id == _selectedPlant!.id,
            orElse: () => _plants.first,
          );
        } else if (widget.initialPlantId != null &&
            widget.initialPlantId!.isNotEmpty) {
          _selectedPlant = _plants.firstWhere(
            (p) => p.id == widget.initialPlantId,
            orElse: () => _plants.first,
          );
        } else {
          _selectedPlant = _plants.firstWhere(
            (p) => p.isActive,
            orElse: () => _plants.first,
          );
        }

        final currentExamCount = _selectedPlant!.scanCount;

        _currentCondition = resolveDashboardCondition(_plantCount, currentExamCount);

        if (_currentCondition == MonitoringDashboardCondition.singleDiagnosis ||
            _currentCondition == MonitoringDashboardCondition.multipleDiagnosis) {
          _recentDiagnoses = await _effectiveDiagnosisRepo.getRecentDiagnoses(_selectedPlant!.id, limit: 2);
          _latestDiagnosis = _recentDiagnoses.isNotEmpty
              ? _recentDiagnoses.first
              : await _effectiveDiagnosisRepo.getLatestDiagnosis(_selectedPlant!.id);
          _activeTreatment = await widget.treatmentRepository.getActiveTreatmentSummary(_selectedPlant!.id);

          if (_currentCondition == MonitoringDashboardCondition.multipleDiagnosis && _recentDiagnoses.length >= 2) {
            _progressTrend = resolveProgressTrend(_recentDiagnoses[1], _recentDiagnoses[0]);
          } else {
            _progressTrend = null;
          }
        } else {
          _recentDiagnoses = [];
          _latestDiagnosis = null;
          _activeTreatment = null;
          _progressTrend = null;
        }
      }
    } catch (_) {
      _currentCondition = MonitoringDashboardCondition.noPlant;
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleAddPlant() {
    if (widget.onNavigateToAddPlant != null) {
      widget.onNavigateToAddPlant!();
      return;
    }

    if (widget.showDebugControls) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: const RoundedRectangleBorder(borderRadius: AppSizes.roundedL),
          title: const Row(
            children: [
              Icon(Icons.eco_rounded, color: MonitoringConstants.primaryActionGreen),
              SizedBox(width: AppSizes.p8),
              Text('Simulasi Tambah Tanaman', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            'Tombol ini akan membuka form "Tambah Tanaman" milik Anggota 1.\n\n'
            '[DEBUG ONLY] Simulasikan 1 tanaman terdaftar untuk melihat transisi ke Kondisi 2 (27_Belum_Ada_Pemeriksaan)?',
            style: TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: MonitoringConstants.primaryActionGreen,
                foregroundColor: AppColors.textWhite,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _plantCount = 1;
                  _plants = [
                    const PlantSummary(
                      id: 'plant_cherry_a',
                      name: 'Tomat Cherry Blok A',
                      imagePath: 'assets/images/hero_tomatoes.webp',
                      isActive: true,
                      scanCount: 0,
                    ),
                  ];
                  _selectedPlant = _plants.first;
                  _currentCondition = resolveDashboardCondition(1, 0);
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Simulasi: Berhasil menambahkan tanaman. Berpindah ke Kondisi 2.'),
                    backgroundColor: MonitoringConstants.primaryActionGreen,
                  ),
                );
              },
              child: const Text('Simulasi Tambah Tanaman'),
            ),
          ],
        ),
      );
    } else {
      Navigator.pushNamed(context, '/add-plant').then((_) => _loadDashboardData());
    }
  }

  void _handleScanPlant() {
    final plantId = _selectedPlant?.id ?? '';

    if (widget.onNavigateToScan != null) {
      widget.onNavigateToScan!(plantId);
      return;
    }

    if (widget.showDebugControls) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: const RoundedRectangleBorder(borderRadius: AppSizes.roundedL),
          title: const Row(
            children: [
              Icon(Icons.crop_free_rounded, color: MonitoringConstants.primaryActionGreen),
              SizedBox(width: AppSizes.p8),
              Text('Simulasi Pemindaian AI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: Text(
            'Tombol ini mengarahkan ke modul Pemindaian & Kamera TFLite milik Anggota 1.\n\n'
            '[DEBUG ONLY] Simulasikan pemindaian berhasil disimpan untuk ${_selectedPlant?.name ?? 'Tanaman'} '
            'agar dashboard berpindah ke Kondisi 3 (1 Pemeriksaan)?',
            style: const TextStyle(fontSize: 13),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup', style: TextStyle(color: AppColors.textMuted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: MonitoringConstants.primaryActionGreen,
                foregroundColor: AppColors.textWhite,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _selectedPlant = _selectedPlant?.copyWith(scanCount: 1);
                  _currentCondition = resolveDashboardCondition(_plantCount, 1);
                  _latestDiagnosis = DiagnosisSummary(
                    scanId: 'scan_001',
                    diseaseName: 'Early Blight',
                    confidence: 0.94,
                    date: DateTime(2026, 10, 6),
                    photoPath: null,
                  );
                  _activeTreatment = 'Semprot Fungisida Mankozeb 2g/L (Hari ke-3)';
                });
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Simulasi: Hasil diagnosis tersimpan. Berpindah ke Kondisi 3.'),
                    backgroundColor: MonitoringConstants.primaryActionGreen,
                  ),
                );
              },
              child: const Text('Simulasi Simpan Diagnosis'),
            ),
          ],
        ),
      );
    } else {
      Navigator.pushNamed(
        context,
        '/scan',
        arguments: {'plantId': plantId},
      ).then((_) => _loadDashboardData());
    }
  }

  void _handleLockedComparisonTap() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
        title: const Row(
          children: [
            Icon(Icons.lock_rounded, color: MonitoringConstants.primaryActionGreen, size: 22.0),
            SizedBox(width: 8.0),
            Text(
              'Belum cukup data',
              style: TextStyle(fontFamily: 'Inter', fontSize: 16.0, fontWeight: FontWeight.w700),
            ),
          ],
        ),
        content: const Text(
          'Tanaman ini baru memiliki satu riwayat pemeriksaan. '
          'Lakukan pemeriksaan kembali untuk membandingkan perkembangan kondisi tanaman.',
          style: TextStyle(fontFamily: 'Inter', fontSize: 13.0, height: 1.4, color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: MonitoringConstants.primaryActionGreen,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _handleScanPlant();
            },
            child: const Text('Lakukan Pemeriksaan', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _handleNotificationTap() {
    if (widget.onNavigateToNotifications != null) {
      widget.onNavigateToNotifications!();
      return;
    }

    setState(() {
      _hasUnreadNotification = false;
    });

    bool hasProvider = false;
    try {
      context.read<NotificationProvider>();
      hasProvider = true;
    } catch (_) {}
    if (hasProvider) {
      NotificationCenterSheet.show(context);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Membuka Pusat Notifikasi (Tab Monitoring)...'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _openTimeline(String plantId) {
    if (widget.onOpenTimeline != null) {
      widget.onOpenTimeline!(plantId);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TimelineScreen(
          plantId: plantId,
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          treatmentRepository: widget.treatmentRepository,
          showDebugControls: widget.showDebugControls,
          onNavigateToScan: widget.onNavigateToScan,
          onOpenExamination: widget.onOpenExamination,
          onOpenComparison: widget.onOpenComparison != null
              ? (pId, scanA, scanB) => widget.onOpenComparison!(pId)
              : null,
        ),
      ),
    );
  }

  void _openComparison(
    String plantId, {
    String? olderScanId,
    String? newerScanId,
  }) {
    if (widget.onOpenComparison != null) {
      widget.onOpenComparison!(plantId);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ComparisonScreen(
          plantId: plantId,
          initialOlderScanId: olderScanId,
          initialNewerScanId: newerScanId,
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          treatmentRepository: widget.treatmentRepository,
          recordRepository:
              widget.recordRepository ?? InMemoryMonitoringRecordRepository.shared,
          showDebugControls: widget.showDebugControls,
          onNavigateToScan: widget.onNavigateToScan,
          onOpenExamination: widget.onOpenExamination,
        ),
      ),
    );
  }

  void _openStatistics(String plantId) {
    if (widget.onOpenStatistics != null) {
      widget.onOpenStatistics!(plantId);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StatisticsScreen(
          plantId: plantId,
          diagnosisRepository: _effectiveDiagnosisRepo,
          showDebugControls: widget.showDebugControls,
          onNavigateToScan: widget.onNavigateToScan,
          defaultPlantIdForScan: plantId,
        ),
      ),
    );
  }

  void _openReport(String plantId) {
    if (widget.onOpenReport != null) {
      widget.onOpenReport!(plantId);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RecapScreen(
          plantId: plantId,
          plantRepository: widget.plantRepository,
          diagnosisRepository: _effectiveDiagnosisRepo,
          recordRepository:
              widget.recordRepository ?? InMemoryMonitoringRecordRepository.shared,
          showDebugControls: widget.showDebugControls,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MonitoringConstants.screenBackground,
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            SingleChildScrollView(
              controller: _scrollController,
              physics: _isDropdownOpen
                  ? const NeverScrollableScrollPhysics()
                  : const AlwaysScrollableScrollPhysics(),
              child: Column(
                children: [
                  _buildHeaderSection(),

                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 60.0),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: MonitoringConstants.primaryActionGreen,
                        ),
                      ),
                    )
                  else
                    _buildConditionContent(),

                  const SizedBox(height: 24.0),
                ],
              ),
            ),

            if (_isDropdownOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    setState(() {
                      _isDropdownOpen = false;
                    });
                  },
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.40),
                  ),
                ),
              ),

            if (_isDropdownOpen && _selectedPlant != null)
              Positioned(
                top: MediaQuery.of(context).padding.top + 14.0 + 20.0 + 16.0 + 67.0 + 24.0,
                left: 24.0,
                right: 24.0,
                child: MonitoredPlantDropdownMenu(
                  plants: _plants,
                  selectedPlant: _selectedPlant!,
                  onPlantSelected: (plant) {
                    setState(() {
                      _selectedPlant = plant;
                      _isDropdownOpen = false;
                    });
                    _loadDashboardData();
                  },
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: widget.showBottomNav
          ? const MonitoringBottomNavBar(activeIndex: 4)
          : null,
    );
  }

  Widget _buildHeaderSection() {
    final showPlantCard = !_isLoading &&
        _currentCondition != MonitoringDashboardCondition.noPlant &&
        _selectedPlant != null;

    if (!showPlantCard) {
      return MonitoringHeader(
        title: 'Monitoring Tanaman',
        hasUnreadNotification: _hasUnreadNotification,
        onNotificationTap: _handleNotificationTap,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 67.0),
          child: MonitoringHeader(
            title: 'Monitoring Tanaman',
            hasUnreadNotification: _hasUnreadNotification,
            onNotificationTap: _handleNotificationTap,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: MonitoredPlantCard(
              plant: _selectedPlant!,
              isDropdownOpen: _isDropdownOpen,
              onDropdownTap: _handleDropdownToggle,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConditionContent() {
    switch (_currentCondition) {
      case MonitoringDashboardCondition.noPlant:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24.0),
          child: MonitoringEmptyState(
            onAddPlant: _handleAddPlant,
          ),
        );

      case MonitoringDashboardCondition.hasPlantsNoDiagnosis:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MonitoringNoExaminationState(
                plantName: _selectedPlant?.name ?? 'Tanaman',
                onScanPressed: _handleScanPlant,
              ),

              if (widget.showDebugControls) ...[
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 8.0,
                  alignment: WrapAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _plantCount = 0;
                          _plants = [];
                          _selectedPlant = null;
                          _currentCondition = resolveDashboardCondition(0, 0);
                        });
                      },
                      icon: const Icon(Icons.arrow_back, size: 16),
                      label: const Text('Ke Kondisi 1 (Belum Ada Tanaman)', style: TextStyle(fontSize: 11)),
                    ),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _selectedPlant = _selectedPlant?.copyWith(scanCount: 1);
                          _currentCondition = resolveDashboardCondition(_plantCount, 1);
                          _latestDiagnosis = DiagnosisSummary(
                            scanId: 'scan_001',
                            diseaseName: 'Early Blight',
                            confidence: 0.94,
                            date: DateTime(2026, 10, 6),
                            photoPath: null,
                          );
                          _activeTreatment = 'Semprot Fungisida Mankozeb 2g/L (Hari ke-3)';
                        });
                      },
                      icon: const Icon(Icons.arrow_forward, size: 16),
                      label: const Text('Ke Kondisi 3 (1 Pemeriksaan)', style: TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );

      case MonitoringDashboardCondition.singleDiagnosis:
        return _buildSingleDiagnosisContent();

      case MonitoringDashboardCondition.multipleDiagnosis:
        return _buildMultipleDiagnosisContent();
    }
  }

  Widget _buildSingleDiagnosisContent() {
    final plantId = _selectedPlant?.id ?? '';
    final scanCount = _selectedPlant?.scanCount ?? 1;
    final diseaseName = _latestDiagnosis?.diseaseName ?? 'Early Blight';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (kDebugMode)
            Offstage(
              child: Text('${_selectedPlant?.name}: 1 Pemeriksaan Tersimpan'),
            ),

          ProgressSummaryCard(
            title: 'Baru 1 pemeriksaan',
            diseaseName: diseaseName,
          ),

          const SizedBox(height: 18.0),

          const Text(
            'Fitur Analisis & Pemantauan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: 12.0),

          Row(
            children: [
              Expanded(
                child: FeatureCard(
                  title: 'Timeline',
                  subtitle: 'Kronologi pemeriksaan',
                  actionText: '$scanCount Catatan',
                  icon: Icons.trending_up_rounded,
                  isLocked: false,
                  onTap: () => _openTimeline(plantId),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: FeatureCard(
                  title: 'Perbandingan',
                  subtitle: 'Butuh 2 pemeriksaan',
                  icon: Icons.balance_rounded,
                  isLocked: true,
                  onLockedTap: _handleLockedComparisonTap,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12.0),

          Row(
            children: [
              Expanded(
                child: FeatureCard(
                  title: 'Statistik',
                  subtitle: 'Grafik tren kebun',
                  actionText: 'Lihat Grafik',
                  icon: Icons.bar_chart_rounded,
                  isLocked: false,
                  onTap: () => _openStatistics(plantId),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: FeatureCard(
                  title: 'Rekap Laporan',
                  subtitle: 'Evaluasi & cetak PDF',
                  actionText: 'Buka Rekap',
                  icon: Icons.description_rounded,
                  isLocked: false,
                  onTap: () => _openReport(plantId),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20.0),

          _buildLatestScanSection(),

          if (widget.showDebugControls) ...[
            const SizedBox(height: 24.0),
            Center(
              child: Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedPlant = _selectedPlant?.copyWith(scanCount: 0);
                        _currentCondition = resolveDashboardCondition(_plantCount, 0);
                      });
                    },
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Ke Kondisi 2 (0 Pemeriksaan)', style: TextStyle(fontSize: 11)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final recent = await _effectiveDiagnosisRepo.getRecentDiagnoses(
                        _selectedPlant?.id ?? 'plant_cherry_a',
                        limit: 2,
                      );
                      setState(() {
                        _selectedPlant = _selectedPlant?.copyWith(scanCount: 2);
                        _currentCondition = resolveDashboardCondition(_plantCount, 2);
                        _recentDiagnoses = recent;
                        if (_recentDiagnoses.isNotEmpty) {
                          _latestDiagnosis = _recentDiagnoses.first;
                        }
                        if (_recentDiagnoses.length >= 2) {
                          _progressTrend = resolveProgressTrend(_recentDiagnoses[1], _recentDiagnoses[0]);
                        } else {
                          _progressTrend = ProgressTrend.improved;
                        }
                      });
                    },
                    icon: const Icon(Icons.arrow_forward, size: 16),
                    label: const Text('Ke Kondisi 4 (>= 2 Pemeriksaan)', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16.0),
        ],
      ),
    );
  }

  Widget _buildMultipleDiagnosisContent() {
    final plantId = _selectedPlant?.id ?? '';
    final scanCount = _selectedPlant?.scanCount ?? _recentDiagnoses.length;
    final latestDisease = _recentDiagnoses.isNotEmpty
        ? _recentDiagnoses.first.diseaseName
        : (_latestDiagnosis?.diseaseName ?? 'Early Blight');
    final previousDisease = _recentDiagnoses.length >= 2
        ? _recentDiagnoses[1].diseaseName
        : 'Early Blight';
    final trend = _progressTrend ?? ProgressTrend.same;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (kDebugMode)
            Offstage(
              child: Text('${_selectedPlant?.name}: $scanCount Pemeriksaan Tersimpan'),
            ),

          ProgressSummaryCard.multipleDiagnosis(
            trend: trend,
            examCount: scanCount,
            latestDiseaseName: latestDisease,
            previousDiseaseName: previousDisease,
          ),

          const SizedBox(height: 18.0),

          const Text(
            'Fitur Analisis & Pemantauan',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),

          const SizedBox(height: 12.0),

          Row(
            children: [
              Expanded(
                child: FeatureCard(
                  title: 'Timeline',
                  subtitle: 'Kronologi pemeriksaan',
                  actionText: '$scanCount Catatan',
                  icon: Icons.trending_up_rounded,
                  isLocked: false,
                  onTap: () => _openTimeline(plantId),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: FeatureCard(
                  title: 'Perbandingan',
                  subtitle: 'Bandingkan 2 foto',
                  actionText: 'Bandingkan',
                  icon: Icons.balance_rounded,
                  isLocked: false,
                  onTap: () => _openComparison(plantId),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12.0),

          Row(
            children: [
              Expanded(
                child: FeatureCard(
                  title: 'Statistik',
                  subtitle: 'Grafik tren kebun',
                  actionText: 'Lihat Grafik',
                  icon: Icons.bar_chart_rounded,
                  isLocked: false,
                  onTap: () => _openStatistics(plantId),
                ),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: FeatureCard(
                  title: 'Rekap Laporan',
                  subtitle: 'Evaluasi & cetak PDF',
                  actionText: 'Buka Rekap',
                  icon: Icons.description_rounded,
                  isLocked: false,
                  onTap: () => _openReport(plantId),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20.0),

          _buildLatestScanSection(trend: _progressTrend),

          if (widget.showDebugControls) ...[
            const SizedBox(height: 24.0),
            Center(
              child: Wrap(
                spacing: 8.0,
                runSpacing: 8.0,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedPlant = _selectedPlant?.copyWith(scanCount: 0);
                        _currentCondition = resolveDashboardCondition(_plantCount, 0);
                        _latestDiagnosis = null;
                        _activeTreatment = null;
                        _recentDiagnoses = [];
                        _progressTrend = null;
                      });
                    },
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Ke Kondisi 2 (0 Pemeriksaan)', style: TextStyle(fontSize: 11)),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedPlant = _selectedPlant?.copyWith(scanCount: 1);
                        _currentCondition = resolveDashboardCondition(_plantCount, 1);
                        _progressTrend = null;
                      });
                    },
                    icon: const Icon(Icons.arrow_back, size: 16),
                    label: const Text('Ke Kondisi 3 (1 Pemeriksaan)', style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16.0),
        ],
      ),
    );
  }

  Widget _buildLatestScanSection({ProgressTrend? trend}) {
    final diagnosis = _latestDiagnosis;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Scan Terakhir',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14.0,
            fontWeight: FontWeight.w700,
            color: Colors.black,
          ),
        ),
        const SizedBox(height: 10.0),
        if (diagnosis != null)
          LatestExaminationCard(
            diagnosis: diagnosis,
            trend: trend,
            activeTreatment: _activeTreatment,
            onTap: _openLatestScanDetail,
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Text(
              'Tanaman ini belum memiliki riwayat scan.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12.5,
                color: Color(0xFF6B7280),
              ),
            ),
          ),
      ],
    );
  }

  void _openLatestScanDetail(String scanId) {
    if (widget.onOpenExamination != null) {
      widget.onOpenExamination!(scanId);
      return;
    }

    ScanHistoryItem? matchedItem;
    try {
      final scanProvider = context.read<ScanHistoryProvider>();
      final match = scanProvider.items.where((e) => e.id == scanId);
      if (match.isNotEmpty) {
        matchedItem = match.first;
      } else if (_selectedPlant != null) {
        final plantScans = scanProvider.getScansForPlant(
          plantId: _selectedPlant!.id,
          plantName: _selectedPlant!.name,
        );
        if (plantScans.isNotEmpty) {
          final sorted = List<ScanHistoryItem>.from(plantScans)
            ..sort((a, b) => b.date.compareTo(a.date));
          matchedItem = sorted.first;
        }
      }
    } catch (_) {}

    if (matchedItem != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ScanHistoryDetailScreen(item: matchedItem),
        ),
      );
      return;
    }

    final diag = _latestDiagnosis;
    if (diag != null && _selectedPlant != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ScanHistoryDetailScreen(
            imagePath: diag.photoPath,
            plantName: _selectedPlant!.name,
            diagnosisText:
                'Diagnosis: ${diag.diseaseName} (${(diag.confidence * 100).toStringAsFixed(1)}% Akurat)',
            initialNotes: diag.note,
            status: diag.diseaseName.toLowerCase().contains('sehat')
                ? 'Sehat'
                : 'Sedang',
          ),
        ),
      );
    } else if (widget.showDebugControls) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Buka detail pemeriksaan $scanId')),
      );
    }
  }
}
