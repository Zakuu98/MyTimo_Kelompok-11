import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/plant_model.dart';
import '../../providers/plant_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/mytimo_bottom_nav.dart';

class EditPlantScreen extends StatefulWidget {
  final PlantModel plant;

  const EditPlantScreen({
    super.key,
    required this.plant,
  });

  @override
  State<EditPlantScreen> createState() => _EditPlantScreenState();
}

class _EditPlantScreenState extends State<EditPlantScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _varietyController;
  late final TextEditingController _dateController;
  late final TextEditingController _locationController;
  late final TextEditingController _notesController;

  DateTime? _selectedDate;
  bool _submittedOnce = false;

  final List<String> _monthsIndo = const [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.plant.name);
    _varietyController = TextEditingController(
      text: widget.plant.variety.trim() == '-' ? '' : widget.plant.variety.trim(),
    );
    _dateController = TextEditingController(
      text: widget.plant.plantingDate ?? '05 Agustus 2026',
    );
    _locationController = TextEditingController(text: widget.plant.location);
    _notesController = TextEditingController(
      text: widget.plant.notes ?? 'Daun bawah mulai membaik pasca pemangkasan.',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _varietyController.dispose();
    _dateController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF178401),
              onPrimary: Colors.white,
              onSurface: Color(0xFF111827),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text =
            '${picked.day < 10 ? '0${picked.day}' : '${picked.day}'} ${_monthsIndo[picked.month - 1]} ${picked.year}';
      });
    }
  }

  void _submit() {
    setState(() {
      _submittedOnce = true;
    });

    final name = _nameController.text.trim();
    final date = _dateController.text.trim();
    final location = _locationController.text.trim();

    final bool isNameEmpty = name.isEmpty;
    final bool isDateEmpty = date.isEmpty;
    final bool isLocationEmpty = location.isEmpty;

    if (isNameEmpty || isDateEmpty || isLocationEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Semua kolom bertanda bintang (*) wajib diisi!',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    int updatedHst = widget.plant.hst;
    if (_selectedDate != null) {
      final diff = DateTime.now().difference(_selectedDate!).inDays;
      updatedHst = diff >= 0 ? (diff == 0 ? 1 : diff) : widget.plant.hst;
    }

    final updatedPlant = widget.plant.copyWith(
      name: name,
      variety: _varietyController.text.trim().isNotEmpty
          ? _varietyController.text.trim()
          : (widget.plant.variety.trim() == '-' ? '' : widget.plant.variety.trim()),
      hst: updatedHst,
      location: location,
      plantingDate: date,
      notes: _notesController.text.trim(),
    );

    final updated = Provider.of<PlantProvider>(context, listen: false)
        .updatePlant(updatedPlant);
    if (!updated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Data bawaan MyTimo tidak dapat diubah'),
          backgroundColor: Color(0xFFD97706),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.addPlantBackground,
      body: Column(
        children: [
          _buildHeader(topInset),

          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFieldLabel('Nama Tanaman / Blok *'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _nameController,
                      hint: 'Masukkan nama tanaman / blok',
                      iconAsset: 'assets/custom_assets/icons/ic_sprout.png',
                      fallbackIcon: Icons.eco_outlined,
                      hasError:
                          _submittedOnce && _nameController.text.trim().isEmpty,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Varietas'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _varietyController,
                      hint: 'Masukkan varietas (opsional)',
                      iconAsset: 'assets/custom_assets/icons/ic_leaf.png',
                      fallbackIcon: Icons.grass_rounded,
                      hasError: false,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Tanggal Tanam *'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _dateController,
                      hint: 'Pilih tanggal tanam',
                      iconAsset: 'assets/custom_assets/icons/ic_calendar.png',
                      fallbackIcon: Icons.calendar_today_outlined,
                      readOnly: false,
                      onTap: () => _pickDate(context),
                      hasError:
                          _submittedOnce && _dateController.text.trim().isEmpty,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Lokasi / Keterangan *'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _locationController,
                      hint: 'Masukkan lokasi / keterangan',
                      iconAsset: 'assets/custom_assets/icons/ic_pin_outline.png',
                      fallbackIcon: Icons.location_on_outlined,
                      hasError: _submittedOnce &&
                          _locationController.text.trim().isEmpty,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Catatan Pemulihan'),
                    const SizedBox(height: 6),
                    _buildNotesInputContainer(
                      controller: _notesController,
                      hint: 'Tulis catatan pemulihan tanaman...',
                    ),
                    const SizedBox(height: 24),

                    _buildSaveButton(),
                    const SizedBox(height: 24),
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

  Widget _buildHeader(double topInset) {
    return Container(
      height: topInset + 64,
      decoration: const BoxDecoration(
        gradient: AppColors.addPlantHeaderGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x24002600),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: EdgeInsets.only(
        top: topInset + 10,
        left: 20,
        right: 20,
        bottom: 12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 32,
              height: 32,
              alignment: Alignment.centerLeft,
              color: Colors.transparent,
              child: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 8),

          const Expanded(
            child: Text(
              'Edit Tanaman',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: -0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label) {
    final isRequired = label.contains('*');
    return Text(
      label,
      style: TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: isRequired ? Colors.black : const Color(0xFF1F2937),
      ),
    );
  }

  Widget _buildTextInputContainer({
    required TextEditingController controller,
    required String hint,
    required String iconAsset,
    required IconData fallbackIcon,
    bool readOnly = false,
    VoidCallback? onTap,
    required bool hasError,
  }) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasError ? const Color(0xFFDC2626) : AppColors.addPlantInputBorder,
          width: hasError ? 1.5 : 1.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D002600),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          GestureDetector(
            onTap: onTap,
            child: Image.asset(
              iconAsset,
              width: 18,
              height: 18,
              color: const Color(0xFF8E8E8E),
              errorBuilder: (context, error, stackTrace) => Icon(
                fallbackIcon,
                size: 18,
                color: const Color(0xFF8E8E8E),
              ),
            ),
          ),
          const SizedBox(width: 10),

          Expanded(
            child: TextFormField(
              controller: controller,
              readOnly: readOnly,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF9CA3AF),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesInputContainer({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      height: 95,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.addPlantInputBorder,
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: TextFormField(
        controller: controller,
        maxLines: 3,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: Colors.black,
          height: 1.45,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: Color(0xFF9CA3AF),
            height: 1.45,
          ),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        gradient: AppColors.addPlantButtonGradient,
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
          onTap: _submit,
          child: const Center(
            child: Text(
              'Perbarui Data Tanaman',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ),
      ),
    );
  }

}
