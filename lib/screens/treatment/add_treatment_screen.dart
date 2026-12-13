import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/plant_model.dart';
import '../../models/scan_history_model.dart';
import '../../models/treatment_model.dart';
import '../../providers/plant_provider.dart';
import '../../providers/scan_history_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/mytimo_bottom_nav.dart';
import 'widgets/treatment_gradient_header.dart';

class AddTreatmentScreen extends StatefulWidget {
  final String? initialPlantId;
  final String? initialPlantName;
  final String? initialDiseaseName;
  final double? initialConfidence;
  final String? initialScanId;

  const AddTreatmentScreen({
    super.key,
    this.initialPlantId,
    this.initialPlantName,
    this.initialDiseaseName,
    this.initialConfidence,
    this.initialScanId,
  });

  @override
  State<AddTreatmentScreen> createState() => _AddTreatmentScreenState();
}

class _AddTreatmentScreenState extends State<AddTreatmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();

  String _selectedPlant = '';
  DateTime _targetDate = DateTime.now().add(const Duration(days: 14));
  final Set<int> _selectedSteps = {0, 1};
  bool _enableReminder = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  bool _isSaving = false;

  final List<String> _availableSteps = [
    'Pangkas daun berpenyakit & bakar',
    'Semprot fungisida tembaga 2g/L (Pagi)',
    'Atur irigasi & bersihkan mulsa',
    'Monitor 3 hari sekali',
    'Periksa perkembangan penyakit',
    'Semprot pestisida organik',
  ];

  @override
  void initState() {
    super.initState();
    _selectedPlant = widget.initialPlantName ?? '';
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  List<PlantModel> _getPlants(BuildContext context) {
    try {
      return context.watch<PlantProvider>().plants;
    } catch (_) {
      return const [];
    }
  }

  ScanHistoryItem? _findLatestScanForPlant(
    BuildContext context,
    PlantModel? plant,
    String plantName,
  ) {
    try {
      final scanProvider = context.watch<ScanHistoryProvider>();
      final scans = scanProvider.getScansForPlant(
        plantId: plant?.id,
        plantName: plantName,
      );
      if (scans.isEmpty) return null;
      final sorted = List<ScanHistoryItem>.from(scans)
        ..sort((a, b) => b.date.compareTo(a.date));
      return sorted.first;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final plants = _getPlants(context);
    final plantOptions = plants.map((p) => p.name).where((n) => n.isNotEmpty).toList();
    if (plantOptions.isNotEmpty) {
      if (_selectedPlant.isEmpty && widget.initialPlantId != null) {
        final match = plants.where((p) => p.id == widget.initialPlantId);
        if (match.isNotEmpty) _selectedPlant = match.first.name;
      }
      if (!plantOptions.contains(_selectedPlant)) {
        _selectedPlant = plantOptions.first;
      }
    }

    PlantModel? selectedPlantModel;
    for (final p in plants) {
      if (p.name == _selectedPlant) {
        selectedPlantModel = p;
        break;
      }
    }

    final latestScan = _selectedPlant.isNotEmpty
        ? _findLatestScanForPlant(context, selectedPlantModel, _selectedPlant)
        : null;

    final String? resolvedDisease = latestScan?.diseaseName ??
        (widget.initialDiseaseName != null &&
                (_selectedPlant == widget.initialPlantName ||
                    widget.initialPlantName == null)
            ? widget.initialDiseaseName
            : null);
    final String? resolvedDiagnosisId = latestScan?.id ?? widget.initialScanId;
    final String diagnosisDisplay = latestScan != null
        ? '${latestScan.diseaseName} (${latestScan.confidence.toStringAsFixed(1)}%) • ${latestScan.dateTimeText}'
        : (resolvedDisease != null
            ? '$resolvedDisease (${(widget.initialConfidence ?? 0).toStringAsFixed(1)}%)'
            : 'Belum ada hasil scan untuk tanaman ini');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TreatmentGradientHeader(title: 'Buat Rencana Rawat'),
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Tanaman Terkait *'),
                    const SizedBox(height: 8),
                    if (plantOptions.isEmpty)
                      _buildReadOnlyField(
                        text: 'Belum ada tanaman terdaftar',
                        prefixIcon: Icons.eco_outlined,
                        isMuted: true,
                      )
                    else
                      _buildDropdown(
                        value: _selectedPlant,
                        items: plantOptions,
                        prefixIcon: Icons.eco_outlined,
                        onChanged: (val) => setState(() => _selectedPlant = val!),
                      ),
                    const SizedBox(height: 16),

                    _buildLabel('Dasar Diagnosis *'),
                    const SizedBox(height: 8),
                    _buildReadOnlyField(
                      text: diagnosisDisplay,
                      prefixIcon: Icons.document_scanner_outlined,
                      suffixIcon: Icons.lock_outline_rounded,
                      isMuted: resolvedDisease == null,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      resolvedDisease != null
                          ? 'Diambil otomatis dari hasil scan terakhir (terkunci).'
                          : 'Lakukan pemindaian pada tanaman ini terlebih dahulu untuk mengisi dasar diagnosis.',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        color: resolvedDisease != null
                            ? const Color(0xFF106804)
                            : const Color(0xFFD97706),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Judul Tindakan *'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _titleController,
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Judul wajib diisi'
                            : null,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Color(0xFF111827),
                        ),
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Pemulihan Early Blight Daun Bawah',
                          hintStyle: TextStyle(
                            fontFamily: 'Inter',
                            color: Color(0xFF8E8E8E),
                            fontSize: 13.5,
                          ),
                          prefixIcon: Icon(
                            Icons.edit_outlined,
                            color: Color(0xFF8E8E8E),
                            size: 19,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    _buildLabel('Pilih Langkah Tindakan (* Min 1)'),
                    const SizedBox(height: 8),
                    ..._availableSteps.asMap().entries.map((e) {
                      final isSelected = _selectedSteps.contains(e.key);
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (isSelected) {
                            _selectedSteps.remove(e.key);
                          } else {
                            _selectedSteps.add(e.key);
                          }
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFEAF9E7)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF178401)
                                  : const Color(0xFFE5E7EB),
                              width: isSelected ? 1.5 : 1,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0A002600),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFF178401)
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF178401)
                                        : const Color(0xFF9CA3AF),
                                    width: 1.8,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 14,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  e.value,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    color: isSelected
                                        ? const Color(0xFF106804)
                                        : const Color(0xFF1F2937),
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 18),

                    _buildLabel('Target Tanggal Selesai *'),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickDate,
                      child: _buildInputContainer(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 18,
                                color: Color(0xFF178401),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _formatDate(_targetDate),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 14,
                                    color: Color(0xFF111827),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 22,
                                color: Color(0xFF8E8E8E),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildInputContainer(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.notifications_active_outlined,
                                  size: 19,
                                  color: Color(0xFF178401),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Pengingat Jadwal Penanganan',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF111827),
                                    ),
                                  ),
                                ),
                                Switch(
                                  value: _enableReminder,
                                  activeThumbColor: const Color(0xFF178401),
                                  onChanged: (v) =>
                                      setState(() => _enableReminder = v),
                                ),
                              ],
                            ),
                            if (_enableReminder) ...[
                              const Divider(height: 12),
                              InkWell(
                                onTap: () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: _reminderTime,
                                  );
                                  if (picked != null) {
                                    setState(() => _reminderTime = picked);
                                  }
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.access_time_rounded,
                                        size: 17,
                                        color: Color(0xFF6B7280),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Jam pengingat: ${_reminderTime.format(context)}',
                                        style: const TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          color: Color(0xFF374151),
                                        ),
                                      ),
                                      const Spacer(),
                                      const Text(
                                        'Ubah',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF178401),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF389D33), Color(0xFF178401)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x38002600),
                            blurRadius: 14,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _isSaving
                              ? null
                              : () => _savePlan(
                                    plantId: selectedPlantModel?.id,
                                    resolvedDisease: resolvedDisease,
                                    diagnosisId: resolvedDiagnosisId,
                                  ),
                          child: Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isSaving)
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                const SizedBox(width: 8),
                                Text(
                                  _isSaving
                                      ? 'Menyimpan...'
                                      : 'Simpan Rencana Penanganan',
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const MyTimoBottomNav(activeIndex: 1),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: Colors.black,
      ),
    );
  }

  Widget _buildInputContainer({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFDF4B2C),
          width: 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D002600),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildReadOnlyField({
    required String text,
    required IconData prefixIcon,
    IconData? suffixIcon,
    bool isMuted = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD1D5DB),
          width: 1.0,
        ),
      ),
      child: TextFormField(
        key: ValueKey(text),
        initialValue: text,
        readOnly: true,
        enabled: false,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: isMuted ? const Color(0xFF6B7280) : const Color(0xFF111827),
        ),
        decoration: InputDecoration(
          prefixIcon: Icon(prefixIcon, color: const Color(0xFF6B7280), size: 19),
          suffixIcon: suffixIcon != null
              ? Icon(suffixIcon, color: const Color(0xFF6B7280), size: 18)
              : null,
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required IconData prefixIcon,
    required void Function(String?) onChanged,
  }) {
    return _buildInputContainer(
      child: DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        isDense: true,
        icon: const Padding(
          padding: EdgeInsets.only(left: 8),
          child: Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 22,
            color: Color(0xFF8E8E8E),
          ),
        ),
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          color: Color(0xFF111827),
        ),
        decoration: InputDecoration(
          prefixIcon: Icon(prefixIcon, color: const Color(0xFF8E8E8E), size: 19),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.fromLTRB(14, 14, 14, 14),
        ),
        items: items
            .map((item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ))
            .toList(),
        onChanged: onChanged,
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primaryGreen),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  void _savePlan({
    String? plantId,
    String? resolvedDisease,
    String? diagnosisId,
  }) {
    if (_selectedPlant.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Daftarkan tanaman terlebih dahulu'),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }
    if (resolvedDisease == null || resolvedDisease.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lakukan pemindaian terlebih dahulu untuk dasar diagnosis'),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSteps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih minimal 1 langkah tindakan'),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Judul tindakan wajib diisi'),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final provider = context.read<TreatmentProvider>();
    final planId = provider.generateId();

    final selectedStepList = _selectedSteps.map((i) => _availableSteps[i]).toList();

    final effectiveTargetDate = _enableReminder
        ? DateTime(
            _targetDate.year,
            _targetDate.month,
            _targetDate.day,
            _reminderTime.hour,
            _reminderTime.minute,
          )
        : DateTime(_targetDate.year, _targetDate.month, _targetDate.day);

    final newPlan = TreatmentPlan(
      id: planId,
      plantId: plantId,
      plantName: _selectedPlant,
      diseaseName: resolvedDisease,
      diagnosisId: diagnosisId,
      createdAt: DateTime.now(),
      targetDate: effectiveTargetDate,
      status: TreatmentStatus.sedangBerjalan,
      priority: TreatmentPriority.sedang,
      notes: '',
      steps: selectedStepList.asMap().entries.map((e) {
        return TreatmentStep(
          id: '$planId-step-${e.key}',
          description: e.value,
        );
      }).toList(),
    );

    final reminderAt = _enableReminder ? effectiveTargetDate : null;
    provider.createPlan(newPlan, reminderAt: reminderAt);
    setState(() => _isSaving = false);

    AppToast.showSuccess(
      context,
      title: 'Rencana Dibuat!',
      subtitle: 'Rencana penanganan berhasil disimpan.',
      duration: const Duration(milliseconds: 2200),
    );
    Navigator.pop(context);
  }
}
