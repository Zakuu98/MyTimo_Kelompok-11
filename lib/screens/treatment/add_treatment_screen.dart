import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/treatment_model.dart';
import '../../providers/plant_provider.dart';
import '../../providers/treatment_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/mytimo_bottom_nav.dart';
import 'widgets/treatment_gradient_header.dart';

/// Screen 24: Buat Rencana Rawat
/// Anggota 3: Athaya Nasywa Mahira - 2411523028
class AddTreatmentScreen extends StatefulWidget {
  final String? initialDiseaseName;
  final double? initialConfidence;

  const AddTreatmentScreen({
    super.key,
    this.initialDiseaseName,
    this.initialConfidence,
  });

  @override
  State<AddTreatmentScreen> createState() => _AddTreatmentScreenState();
}

class _AddTreatmentScreenState extends State<AddTreatmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();

  String _selectedPlant = 'Tomat Cherry Blok A';
  String _selectedDiagnosis = 'Early Blight (94.2%) • 06 Okt 2026';
  DateTime _targetDate = DateTime.now().add(const Duration(days: 14));
  final Set<int> _selectedSteps = {0, 1}; // default 2 step terpilih
  bool _isSaving = false;

  final List<String> _plantOptions = [
    'Tomat Cherry Blok A',
    'Tomat Servo Bedeng 1',
    'Tomat Mawar Bedeng 4',
    'Tomat Sayur Blok C',
  ];

  final List<String> _diagnosisOptions = [
    'Early Blight (94.2%) • 06 Okt 2026',
    'Late Blight (88.5%) • 05 Okt 2026',
    'Leaf Mold (76.1%) • 04 Okt 2026',
    'Tambahkan manual',
  ];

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
    if (widget.initialDiseaseName != null) {
      _selectedDiagnosis = '${widget.initialDiseaseName} (${widget.initialConfidence?.toStringAsFixed(1) ?? '0.0'}%)';
    }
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

  List<String> _getPlantOptions(BuildContext context) {
    try {
      final names = context
          .watch<PlantProvider>()
          .plants
          .map((p) => p.name)
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();
      if (names.isNotEmpty) {
        for (final fallback in _plantOptions) {
          if (!names.contains(fallback)) names.add(fallback);
        }
        return names;
      }
    } catch (_) {}
    return _plantOptions;
  }

  @override
  Widget build(BuildContext context) {
    final plantOptions = _getPlantOptions(context);
    if (!plantOptions.contains(_selectedPlant)) {
      _selectedPlant = plantOptions.first;
    }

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
                    // Tanaman Terkait
                    _buildLabel('Tanaman Terkait *'),
                    const SizedBox(height: 8),
                    _buildDropdown(
                      value: _selectedPlant,
                      items: plantOptions,
                      prefixIcon: Icons.eco_outlined,
                      onChanged: (val) => setState(() => _selectedPlant = val!),
                    ),
                    const SizedBox(height: 16),

                    // Dasar Diagnosis
                    _buildLabel('Dasar Diagnosis *'),
                    const SizedBox(height: 8),
                    _buildDropdown(
                      value: _selectedDiagnosis,
                      items: _diagnosisOptions,
                      prefixIcon: Icons.document_scanner_outlined,
                      onChanged: (val) =>
                          setState(() => _selectedDiagnosis = val!),
                    ),
                    const SizedBox(height: 16),

                    // Judul Tindakan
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

                    // Pilih Langkah Tindakan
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

                    // Target Tanggal Selesai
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
                              Text(
                                _formatDate(_targetDate),
                                style: const TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  color: Color(0xFF111827),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: Color(0xFF8E8E8E),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Tombol Simpan Gradien Hijau MyTimo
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
                          onTap: _isSaving ? null : _savePlan,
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
        icon: const Icon(
          Icons.keyboard_arrow_down_rounded,
          color: Color(0xFF8E8E8E),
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
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
        items: items
            .map((item) => DropdownMenuItem(
                  value: item,
                  child: Text(item, overflow: TextOverflow.ellipsis),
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

  void _savePlan() {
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

    final newPlan = TreatmentPlan(
      id: planId,
      plantName: _selectedPlant,
      diseaseName: _selectedDiagnosis,
      createdAt: DateTime.now(),
      targetDate: _targetDate,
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

    provider.createPlan(newPlan);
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
