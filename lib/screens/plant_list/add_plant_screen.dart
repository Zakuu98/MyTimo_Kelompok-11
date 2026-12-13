import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../database/database_helper.dart';
import '../../models/plant_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/plant_provider.dart';
import '../../services/notification_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/mytimo_bottom_nav.dart';

class AddPlantScreen extends StatefulWidget {
  const AddPlantScreen({super.key});

  @override
  State<AddPlantScreen> createState() => _AddPlantScreenState();
}

class _AddPlantScreenState extends State<AddPlantScreen> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _varietyController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _selectedDate;
  bool _submittedOnce = false;
  bool _enableScanReminder = false;
  DateTime? _reminderDate;
  TimeOfDay? _reminderTime;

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
            '${picked.day} ${_monthsIndo[picked.month - 1]} ${picked.year}';
      });
    }
  }

  Future<void> _pickReminderDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _reminderDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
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
        _reminderDate = picked;
      });
    }
  }

  Future<void> _pickReminderTime(BuildContext context) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ??
          TimeOfDay.fromDateTime(
            DateTime.now().add(const Duration(hours: 1)),
          ),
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
        _reminderTime = picked;
      });
    }
  }

  Future<void> _submit() async {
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

    DateTime? reminderDateTime;
    if (_enableScanReminder) {
      final d = _reminderDate;
      final t = _reminderTime;
      if (d == null || t == null) {
        AppToast.showError(
          context,
          title: 'Jadwal Pengingat Belum Lengkap',
          subtitle: 'Pilih tanggal dan waktu pengingat pemindaian.',
        );
        return;
      }
      reminderDateTime = DateTime(d.year, d.month, d.day, t.hour, t.minute);
      if (!reminderDateTime.isAfter(DateTime.now())) {
        AppToast.showError(
          context,
          title: 'Waktu Pengingat Tidak Valid',
          subtitle: 'Pilih tanggal dan waktu pengingat di masa mendatang.',
        );
        return;
      }
    }

    int calculatedHst = 22;
    if (_selectedDate != null) {
      final diff = DateTime.now().difference(_selectedDate!).inDays;
      calculatedHst = diff >= 0 ? (diff == 0 ? 1 : diff) : 22;
    }

    final newPlant = PlantModel(
      id: 'plt_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      variety: _varietyController.text.trim().isNotEmpty
          ? _varietyController.text.trim()
          : 'Gustavi F1',
      hst: calculatedHst,
      location: location,
      status: 'Belum Dipindai',
      badgeText: 'Belum Scan',
      imagePath: '',
      isNew: true,
      plantingDate: date,
      notes: _notesController.text.trim(),
    );

    Provider.of<PlantProvider>(context, listen: false).addPlant(newPlant);
    try {
      Provider.of<DashboardProvider>(context, listen: false)
          .incrementPlantCount();
    } catch (_) {}

    if (_enableScanReminder && reminderDateTime != null) {
      var userId = DatabaseHelper.demoUserId;
      try {
        userId = Provider.of<AuthProvider>(context, listen: false)
            .activeStorageUserId;
      } catch (_) {}
      try {
        await NotificationService.instance.scheduleNotification(
          userId: userId,
          module: 'modul_1',
          entityId: newPlant.id,
          plantId: newPlant.id,
          title: 'Waktunya Memindai Tanaman!',
          body:
              'Jangan lupa lakukan pemindaian pertama untuk tanaman ${newPlant.name}.',
          scheduledAt: reminderDateTime,
          targetRoute: '/plant-detail',
          extraPayload: {
            'plantId': newPlant.id,
            'plantName': newPlant.name,
          },
        );
      } catch (_) {}
    }

    if (!mounted) return;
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
                      hint: 'Tomat Sayur Blok C',
                      iconAsset: 'assets/custom_assets/icons/ic_sprout.png',
                      fallbackIcon: Icons.eco_outlined,
                      hasError: _submittedOnce && _nameController.text.trim().isEmpty,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Varietas / Jenis (Opsional)'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _varietyController,
                      hint: 'Gustavi F1',
                      iconAsset: 'assets/custom_assets/icons/ic_leaf.png',
                      fallbackIcon: Icons.grass_rounded,
                      hasError: false,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Tanggal Tanam *'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _dateController,
                      hint: '15 September 2026',
                      iconAsset: 'assets/custom_assets/icons/ic_calendar.png',
                      fallbackIcon: Icons.calendar_today_outlined,
                      readOnly: false,
                      onTap: () => _pickDate(context),
                      hasError: _submittedOnce && _dateController.text.trim().isEmpty,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Lokasi / Keterangan *'),
                    const SizedBox(height: 6),
                    _buildTextInputContainer(
                      controller: _locationController,
                      hint: 'Lahan Timur - Bedeng 02',
                      iconAsset: 'assets/custom_assets/icons/ic_pin_outline.png',
                      fallbackIcon: Icons.location_on_outlined,
                      hasError: _submittedOnce &&
                          _locationController.text.trim().isEmpty,
                    ),
                    const SizedBox(height: 16),

                    _buildFieldLabel('Catatan Awal'),
                    const SizedBox(height: 6),
                    _buildNotesInputContainer(
                      controller: _notesController,
                      hint: 'Bibit semai 25 hari, media tanah kompos organik.',
                    ),
                    const SizedBox(height: 16),

                    _buildScanReminderSection(),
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
              'Tambah Tanaman',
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

  Widget _buildScanReminderSection() {
    final dateText = _reminderDate != null
        ? '${_reminderDate!.day} ${_monthsIndo[_reminderDate!.month - 1]} ${_reminderDate!.year}'
        : 'Pilih tanggal';
    final timeText = _reminderTime != null
        ? '${_reminderTime!.hour.toString().padLeft(2, '0')}:${_reminderTime!.minute.toString().padLeft(2, '0')}'
        : 'Pilih waktu';

    return Container(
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF9E7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.notifications_active_outlined,
                  color: Color(0xFF178401),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pengingat Pemindaian',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111827),
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Opsional • Jadwalkan pemindaian pertama',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: _enableScanReminder,
                activeThumbColor: const Color(0xFF178401),
                activeTrackColor: const Color(0xFFC5F3C1),
                onChanged: (enabled) {
                  setState(() {
                    _enableScanReminder = enabled;
                    if (enabled &&
                        (_reminderDate == null || _reminderTime == null)) {
                      final defaultWhen =
                          DateTime.now().add(const Duration(hours: 1));
                      _reminderDate ??= DateTime(
                        defaultWhen.year,
                        defaultWhen.month,
                        defaultWhen.day,
                      );
                      _reminderTime ??= TimeOfDay.fromDateTime(defaultWhen);
                    }
                  });
                },
              ),
            ],
          ),
          if (_enableScanReminder) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _pickReminderDate(context),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.addPlantInputBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: Color(0xFF178401),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              dateText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => _pickReminderTime(context),
                    child: Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppColors.addPlantInputBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 16,
                            color: Color(0xFF178401),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              timeText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF111827),
                              ),
                            ),
                          ),
                        ],
                      ),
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
              'Simpan Data Tanaman',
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
