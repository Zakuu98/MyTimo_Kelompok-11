import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_sizes.dart';
import 'models/monitoring_record_models.dart';
import 'models/plant_summary.dart';
import 'models/progress_trend.dart';
import 'models/statistics_models.dart';
import 'models/timeline_models.dart';
import 'monitoring_constants.dart';
import 'repositories/diagnosis_repository_interface.dart';
import 'repositories/monitoring_record_repository_interface.dart';
import 'repositories/plant_repository_interface.dart';
import 'widgets/monitoring_bottom_nav_bar.dart';
import 'widgets/monitoring_date_helper.dart';
import 'widgets/monitoring_sub_header.dart';

enum _ActiveFormDropdown { none, linkedScan, status }

class MonitoringRecordFormScreen extends StatefulWidget {
  final String plantId;
  final String? recordId;
  final DateTime? initialDate;
  final String? initialLinkedScanId;
  final RecordStatus? initialStatus;
  final DateTime? now;
  final PlantRepositoryInterface plantRepository;
  final DiagnosisRepositoryInterface? diagnosisRepository;
  final MonitoringRecordRepositoryInterface? recordRepository;

  const MonitoringRecordFormScreen({
    super.key,
    required this.plantId,
    this.recordId,
    this.initialDate,
    this.initialLinkedScanId,
    this.initialStatus,
    this.now,
    this.plantRepository = const MockPlantRepository(initialCount: 4),
    this.diagnosisRepository,
    this.recordRepository,
  });

  bool get isEditMode => recordId != null;

  @override
  State<MonitoringRecordFormScreen> createState() =>
      _MonitoringRecordFormScreenState();
}

class _MonitoringRecordFormScreenState
    extends State<MonitoringRecordFormScreen> {
  late final DiagnosisRepositoryInterface _defaultDiagnosisRepo;
  final TextEditingController _noteController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  DiagnosisRepositoryInterface get _effectiveDiagnosisRepo =>
      widget.diagnosisRepository ?? _defaultDiagnosisRepo;

  MonitoringRecordRepositoryInterface get _effectiveRecordRepo =>
      widget.recordRepository ?? InMemoryMonitoringRecordRepository.shared;

  DateTime get _effectiveNow => widget.now ?? DateTime.now();

  bool _isLoading = true;
  bool _recordNotFound = false;
  bool _isSaving = false;
  bool _hasSubmitted = false;
  bool _hasUserEditedStatus = false;

  String _plantName = 'Tanaman';
  MonitoringRecord? _existingRecord;
  List<TimelineEntry> _timelineEntries = const [];

  late DateTime _selectedDate;
  String? _selectedScanId;
  RecordStatus? _selectedStatus;
  _ActiveFormDropdown _activeDropdown = _ActiveFormDropdown.none;
  bool _enableNextCheckReminder = false;
  late DateTime _nextCheckDate;
  TimeOfDay _nextCheckTime = const TimeOfDay(hour: 8, minute: 0);

  @override
  void initState() {
    super.initState();
    _defaultDiagnosisRepo = MockDiagnosisRepository();
    final current = _effectiveNow;
    _selectedDate =
        widget.initialDate ?? DateTime(current.year, current.month, current.day);
    _nextCheckDate = DateTime(current.year, current.month, current.day)
        .add(const Duration(days: 3));
    _selectedStatus = widget.initialStatus;
    _loadData();
  }

  @override
  void dispose() {
    _noteController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    if (mounted) setState(() => _isLoading = true);

    try {
      final plants = await widget.plantRepository.getPlantSummaries();
      PlantSummary? matchedPlant;
      for (final plant in plants) {
        if (plant.id == widget.plantId) {
          matchedPlant = plant;
          break;
        }
      }

      final history =
          await _effectiveDiagnosisRepo.getDiagnosisHistory(widget.plantId);
      final entries = buildTimelineEntries(history);

      MonitoringRecord? existing;
      bool notFound = false;
      if (widget.isEditMode) {
        existing = await _effectiveRecordRepo.getRecord(widget.recordId!);
        if (existing == null) {
          notFound = true;
        }
      }

      if (!mounted) return;
      setState(() {
        _plantName = matchedPlant?.name ?? 'Tanaman';
        _timelineEntries = entries;
        _recordNotFound = notFound;

        if (existing != null) {
          _existingRecord = existing;
          _selectedDate = existing.date;
          _selectedStatus = existing.status;
          final scanExists = existing.linkedScanId != null &&
              entries.any((e) => e.diagnosis.scanId == existing!.linkedScanId);
          _selectedScanId = scanExists ? existing.linkedScanId : null;
          _noteController.text = existing.note;
          if (existing.nextCheckAt != null) {
            _enableNextCheckReminder = true;
            _nextCheckDate = existing.nextCheckAt!;
            _nextCheckTime = TimeOfDay(
              hour: existing.nextCheckAt!.hour,
              minute: existing.nextCheckAt!.minute,
            );
          }
        } else if (!notFound && widget.initialLinkedScanId != null) {
          final scanExists = entries
              .any((e) => e.diagnosis.scanId == widget.initialLinkedScanId);
          _selectedScanId = scanExists ? widget.initialLinkedScanId : null;
        }

        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _recordNotFound = widget.isEditMode;
        _isLoading = false;
      });
    }
  }

  TimelineEntry? _findEntry(String? scanId) {
    if (scanId == null) return null;
    for (final entry in _timelineEntries) {
      if (entry.diagnosis.scanId == scanId) return entry;
    }
    return null;
  }

  String _scanOptionLabel(TimelineEntry entry) {
    final diag = entry.diagnosis;
    final diseaseLabel = isHealthy(diag.diseaseName)
        ? 'Sehat'
        : diseaseDisplayLabel(diag.diseaseName);
    return 'Scan #${entry.sequenceNumber} · '
        '${MonitoringDateHelper.formatShortDate(diag.date)} · '
        '$diseaseLabel';
  }

  Future<void> _pickDate() async {
    if (_isSaving) return;
    setState(() => _activeDropdown = _ActiveFormDropdown.none);

    final now = _effectiveNow;
    final todayOnly = DateTime(now.year, now.month, now.day);
    final firstDate = DateTime(todayOnly.year - 5, 1, 1);

    var initial = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    if (initial.isAfter(todayOnly)) initial = todayOnly;
    if (initial.isBefore(firstDate)) initial = firstDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: todayOnly,
      builder: (ctx, child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: const ColorScheme.light(
              primary: MonitoringConstants.primaryActionGreen,
              onPrimary: AppColors.textWhite,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked != null && mounted) {
      setState(() => _selectedDate = picked);
    }
  }

  void _selectLinkedScan(TimelineEntry? entry) {
    setState(() {
      _selectedScanId = entry?.diagnosis.scanId;
      _activeDropdown = _ActiveFormDropdown.none;

      if (entry != null &&
          !widget.isEditMode &&
          !_hasUserEditedStatus &&
          _selectedStatus == null) {
        final suggested = suggestStatus(
          entry.previousDiagnosis,
          entry.diagnosis,
        );
        if (suggested != null) {
          _selectedStatus = suggested;
        }
      }
    });
  }

  void _selectStatus(RecordStatus status) {
    setState(() {
      _selectedStatus = status;
      _hasUserEditedStatus = true;
      _activeDropdown = _ActiveFormDropdown.none;
    });
  }

  Future<void> _handleSave() async {
    if (_isSaving) return;

    final now = _effectiveNow;
    final validationError = validateRecordForm(
      date: _selectedDate,
      now: now,
      status: _selectedStatus,
    );

    if (validationError != null) {
      setState(() {
        _hasSubmitted = true;
        _activeDropdown = _ActiveFormDropdown.none;
      });
      return;
    }

    setState(() {
      _hasSubmitted = true;
      _isSaving = true;
      _activeDropdown = _ActiveFormDropdown.none;
    });

    try {
      final linkedEntry = _findEntry(_selectedScanId);
      final conditionLabel = linkedEntry != null
          ? conditionLabelForDiagnosis(linkedEntry.diagnosis)
          : null;
      final noteText = _noteController.text.trim();
      final nextCheckAt = _enableNextCheckReminder
          ? DateTime(
              _nextCheckDate.year,
              _nextCheckDate.month,
              _nextCheckDate.day,
              _nextCheckTime.hour,
              _nextCheckTime.minute,
            )
          : null;

      if (widget.isEditMode && _existingRecord != null) {
        final toUpdate = MonitoringRecord(
          id: _existingRecord!.id,
          plantId: _existingRecord!.plantId,
          date: _selectedDate,
          note: noteText,
          status: _selectedStatus!,
          linkedScanId: _selectedScanId,
          conditionLabel: conditionLabel,
          nextCheckAt: nextCheckAt,
          createdAt: _existingRecord!.createdAt,
        );
        await _effectiveRecordRepo.updateRecord(toUpdate);
      } else {
        final toCreate = MonitoringRecord(
          id: '',
          plantId: widget.plantId,
          date: _selectedDate,
          note: noteText,
          status: _selectedStatus!,
          linkedScanId: _selectedScanId,
          conditionLabel: conditionLabel,
          nextCheckAt: nextCheckAt,
          createdAt: now,
        );
        await _effectiveRecordRepo.createRecord(toCreate);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal menyimpan record. Coba lagi.'),
          backgroundColor: MonitoringConstants.cancelButtonRed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  bool get _isDateInvalid {
    if (!_hasSubmitted) return false;
    final now = _effectiveNow;
    final dateOnly =
        DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
    final todayOnly = DateTime(now.year, now.month, now.day);
    return dateOnly.isAfter(todayOnly);
  }

  bool get _isStatusMissing => _hasSubmitted && _selectedStatus == null;

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditMode
        ? 'Edit Record Monitoring'
        : 'Tambah Record Monitoring';

    return Scaffold(
      backgroundColor: MonitoringConstants.screenBackground,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            MonitoringSubHeader(
              title: title,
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
                    else if (_recordNotFound)
                      _buildNotFoundState()
                    else ...[
                      _buildFormCard(),
                      const SizedBox(height: AppSizes.p20),
                      _buildActionButtons(),
                    ],
                    const SizedBox(
                      height: AppSizes.p24 +
                          MonitoringConstants.bottomNavProtrusionHeight,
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

  Widget _buildFormCard() {
    final selectedEntry = _findEntry(_selectedScanId);

    return Container(
      padding: const EdgeInsets.all(AppSizes.p20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius:
            BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildLabel('Tanaman'),
          const SizedBox(height: AppSizes.p6),
          _buildLockedPlantField(),
          const SizedBox(height: AppSizes.p16),

          _buildLabel('Tanggal Pemeriksaan', required: true),
          const SizedBox(height: AppSizes.p6),
          _buildDateField(),
          if (_isDateInvalid) ...[
            const SizedBox(height: AppSizes.p6),
            const Text(
              'Tanggal pemeriksaan tidak boleh melewati hari ini.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: MonitoringConstants.cancelButtonRed,
              ),
            ),
          ],
          const SizedBox(height: AppSizes.p16),

          _buildLabel('Pemeriksaan terkait (opsional)'),
          const SizedBox(height: AppSizes.p6),
          _buildLinkedScanSelector(selectedEntry),
          if (_activeDropdown == _ActiveFormDropdown.linkedScan) ...[
            const SizedBox(height: AppSizes.p6),
            _buildLinkedScanDropdown(),
          ],
          const SizedBox(height: AppSizes.p16),

          _buildLabel('Status perkembangan', required: true),
          const SizedBox(height: AppSizes.p6),
          _buildStatusSelector(),
          if (_isStatusMissing) ...[
            const SizedBox(height: AppSizes.p6),
            const Text(
              'Status perkembangan wajib dipilih.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: MonitoringConstants.cancelButtonRed,
              ),
            ),
          ],
          if (_activeDropdown == _ActiveFormDropdown.status) ...[
            const SizedBox(height: AppSizes.p6),
            _buildStatusDropdown(),
          ],
          const SizedBox(height: AppSizes.p16),

          _buildLabel('Catatan evaluasi'),
          const SizedBox(height: AppSizes.p6),
          _buildNoteField(),
          const SizedBox(height: AppSizes.p16),
          _buildNextCheckReminderSection(),
        ],
      ),
    );
  }

  Widget _buildNextCheckReminderSection() {
    final radius =
        BorderRadius.circular(MonitoringConstants.recordFormFieldRadius);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.p14,
        vertical: AppSizes.p10,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: Border.all(color: MonitoringConstants.emptyCardBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.notifications_active_outlined,
                size: 19,
                color: MonitoringConstants.primaryActionGreen,
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Ingatkan Pemeriksaan Berikutnya',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Switch(
                value: _enableNextCheckReminder,
                activeThumbColor: MonitoringConstants.primaryActionGreen,
                onChanged: _isSaving
                    ? null
                    : (val) => setState(() => _enableNextCheckReminder = val),
              ),
            ],
          ),
          if (_enableNextCheckReminder) ...[
            const Divider(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final now = _effectiveNow;
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _nextCheckDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: now.add(const Duration(days: 365)),
                      );
                      if (picked != null) {
                        setState(() => _nextCheckDate = picked);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_rounded,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${_nextCheckDate.day.toString().padLeft(2, '0')}/${_nextCheckDate.month.toString().padLeft(2, '0')}/${_nextCheckDate.year}',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: _nextCheckTime,
                    );
                    if (picked != null) {
                      setState(() => _nextCheckTime = picked);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _nextCheckTime.format(context),
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: MonitoringConstants.primaryActionGreen,
                          ),
                        ),
                      ],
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

  Widget _buildLabel(String text, {bool required = false}) {
    return RichText(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        children: [
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(
                color: MonitoringConstants.cancelButtonRed,
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLockedPlantField() {
    return Container(
      constraints: const BoxConstraints(
        minHeight: MonitoringConstants.recordFormFieldHeight,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.p14,
        vertical: AppSizes.p12,
      ),
      decoration: BoxDecoration(
        color: MonitoringConstants.recordFormLockedBg,
        borderRadius:
            BorderRadius.circular(MonitoringConstants.recordFormFieldRadius),
        border: Border.all(color: MonitoringConstants.emptyCardBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.eco_rounded,
            size: 18.0,
            color: MonitoringConstants.primaryActionGreen,
          ),
          const SizedBox(width: AppSizes.p8),
          Expanded(
            child: Text(
              _plantName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.0,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.p8),
          const Icon(
            Icons.lock_outline_rounded,
            size: 14.0,
            color: MonitoringConstants.plantLabelColor,
          ),
          const SizedBox(width: AppSizes.p4),
          const Text(
            'Terkunci',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11.0,
              fontWeight: FontWeight.w600,
              color: MonitoringConstants.plantLabelColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateField() {
    final radius =
        BorderRadius.circular(MonitoringConstants.recordFormFieldRadius);

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      child: InkWell(
        key: const Key('record_form_date_field'),
        onTap: _pickDate,
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: MonitoringConstants.recordFormFieldHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.p14,
            vertical: AppSizes.p12,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: _isDateInvalid
                  ? MonitoringConstants.cancelButtonRed
                  : MonitoringConstants.emptyCardBorder,
              width: _isDateInvalid ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 18.0,
                color: MonitoringConstants.primaryActionGreen,
              ),
              const SizedBox(width: AppSizes.p10),
              Expanded(
                child: Text(
                  MonitoringDateHelper.formatShortDate(_selectedDate),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.0,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18.0,
                color: MonitoringConstants.plantLabelColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLinkedScanSelector(TimelineEntry? selectedEntry) {
    final isOpen = _activeDropdown == _ActiveFormDropdown.linkedScan;
    final radius =
        BorderRadius.circular(MonitoringConstants.recordFormFieldRadius);

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      child: InkWell(
        key: const Key('record_form_scan_field'),
        onTap: _isSaving
            ? null
            : () {
                setState(() {
                  _activeDropdown = isOpen
                      ? _ActiveFormDropdown.none
                      : _ActiveFormDropdown.linkedScan;
                });
              },
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: MonitoringConstants.recordFormFieldHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.p14,
            vertical: AppSizes.p12,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: isOpen
                  ? AppColors.borderFocused
                  : MonitoringConstants.emptyCardBorder,
              width: isOpen ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selectedEntry != null
                      ? _scanOptionLabel(selectedEntry)
                      : 'Pilih dari riwayat scan tanaman ini',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13.0,
                    fontWeight: selectedEntry != null
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: selectedEntry != null
                        ? AppColors.textPrimary
                        : MonitoringConstants.plantLabelColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.p8),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0.0,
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

  Widget _buildLinkedScanDropdown() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(
        maxHeight: MonitoringConstants.recordFormDropdownMaxHeight,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: MonitoringConstants.emptyCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 38, 0, 0.16),
            offset: Offset(0, 8),
            blurRadius: 20,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSizes.p6),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildDropdownOption(
              label: 'Tanpa pemeriksaan terkait',
              isSelected: _selectedScanId == null,
              onTap: () => _selectLinkedScan(null),
            ),
            if (_timelineEntries.isNotEmpty) const Divider(height: 1),
            for (int i = 0; i < _timelineEntries.length; i++) ...[
              _buildDropdownOption(
                label: _scanOptionLabel(_timelineEntries[i]),
                isSelected:
                    _selectedScanId == _timelineEntries[i].diagnosis.scanId,
                onTap: () => _selectLinkedScan(_timelineEntries[i]),
              ),
              if (i < _timelineEntries.length - 1) const Divider(height: 1),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatusSelector() {
    final isOpen = _activeDropdown == _ActiveFormDropdown.status;
    final radius =
        BorderRadius.circular(MonitoringConstants.recordFormFieldRadius);

    return Material(
      color: AppColors.surface,
      borderRadius: radius,
      child: InkWell(
        key: const Key('record_form_status_field'),
        onTap: _isSaving
            ? null
            : () {
                setState(() {
                  _activeDropdown = isOpen
                      ? _ActiveFormDropdown.none
                      : _ActiveFormDropdown.status;
                });
              },
        borderRadius: radius,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: MonitoringConstants.recordFormFieldHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.p14,
            vertical: AppSizes.p12,
          ),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: _isStatusMissing
                  ? MonitoringConstants.cancelButtonRed
                  : (isOpen
                      ? AppColors.borderFocused
                      : MonitoringConstants.emptyCardBorder),
              width: (_isStatusMissing || isOpen) ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: _selectedStatus == null
                    ? const Text(
                        'Pilih status perkembangan',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.0,
                          color: MonitoringConstants.plantLabelColor,
                        ),
                      )
                    : Row(
                        children: [
                          _buildStatusDot(_selectedStatus!),
                          const SizedBox(width: AppSizes.p8),
                          Text(
                            _selectedStatus!.label,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13.0,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(width: AppSizes.p8),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0.0,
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

  Widget _buildStatusDropdown() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: MonitoringConstants.emptyCardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(0, 38, 0, 0.16),
            offset: Offset(0, 8),
            blurRadius: 20,
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: AppSizes.p6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < RecordStatus.values.length; i++) ...[
            _buildDropdownOption(
              label: RecordStatus.values[i].label,
              leading: _buildStatusDot(RecordStatus.values[i]),
              isSelected: _selectedStatus == RecordStatus.values[i],
              onTap: () => _selectStatus(RecordStatus.values[i]),
            ),
            if (i < RecordStatus.values.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusDot(RecordStatus status) {
    final Color color;
    switch (status) {
      case RecordStatus.improved:
        color = MonitoringConstants.trendImprovedText;
        break;
      case RecordStatus.worsened:
        color = MonitoringConstants.trendWorsenedText;
        break;
      case RecordStatus.same:
        color = MonitoringConstants.trendSameText;
        break;
    }
    return Container(
      width: 10.0,
      height: 10.0,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }

  Widget _buildDropdownOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Widget? leading,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        color: isSelected
            ? AppColors.primaryGreenSoft.withValues(alpha: 0.35)
            : Colors.transparent,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSizes.p16,
          vertical: AppSizes.p12,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading,
              const SizedBox(width: AppSizes.p10),
            ],
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.0,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? MonitoringConstants.primaryActionGreen
                      : AppColors.textPrimary,
                ),
              ),
            ),
            if (isSelected) ...[
              const SizedBox(width: AppSizes.p8),
              const Icon(
                Icons.check_circle_rounded,
                color: MonitoringConstants.primaryActionGreen,
                size: 18.0,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNoteField() {
    final radius =
        BorderRadius.circular(MonitoringConstants.recordFormFieldRadius);

    return TextField(
      key: const Key('record_form_note_field'),
      controller: _noteController,
      enabled: !_isSaving,
      minLines: 4,
      maxLines: 6,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13.0,
        height: 1.4,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: 'Tuliskan catatan perkembangan tanaman...',
        hintStyle: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.0,
          color: MonitoringConstants.plantLabelColor,
        ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.all(AppSizes.p14),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide:
              const BorderSide(color: MonitoringConstants.emptyCardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide:
              const BorderSide(color: MonitoringConstants.emptyCardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide:
              const BorderSide(color: AppColors.borderFocused, width: 1.4),
        ),
      ),
    );
  }

  Widget _buildActionButtons() {
    final saveLabel =
        widget.isEditMode ? 'Simpan Perubahan' : 'Simpan Record';
    final radius =
        BorderRadius.circular(MonitoringConstants.recordFormButtonRadius);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: AppSizes.buttonHeight,
          decoration: BoxDecoration(
            gradient: _isSaving
                ? null
                : MonitoringConstants.compareButtonGradient,
            color: _isSaving
                ? MonitoringConstants.compareButtonDisabledBg
                : null,
            borderRadius: radius,
            boxShadow:
                _isSaving ? null : MonitoringConstants.compareButtonShadow,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: radius,
            child: InkWell(
              onTap: _isSaving ? null : _handleSave,
              borderRadius: radius,
              child: Center(
                child: _isSaving
                    ? const SizedBox(
                        width: 20.0,
                        height: 20.0,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.textWhite,
                        ),
                      )
                    : Text(
                        saveLabel,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textWhite,
                        ),
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.p12),
        OutlinedButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(
              double.infinity,
              MonitoringConstants.recordFormButtonHeight,
            ),
            shape: RoundedRectangleBorder(borderRadius: radius),
            side: const BorderSide(
              color: MonitoringConstants.emptyCardBorder,
              width: 1.0,
            ),
            backgroundColor: AppColors.surface,
            foregroundColor: Colors.black,
          ),
          child: const Text(
            'Batal',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.0,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotFoundState() {
    return Container(
      padding: const EdgeInsets.all(AppSizes.p24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius:
            BorderRadius.circular(MonitoringConstants.comparisonCardRadius),
        boxShadow: MonitoringConstants.featureCardShadow,
      ),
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
                borderRadius: BorderRadius.circular(
                  MonitoringConstants.comparisonActionRadius,
                ),
              ),
            ),
            child: const Text(
              'Kembali',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
