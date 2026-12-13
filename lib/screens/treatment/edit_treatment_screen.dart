import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/treatment_model.dart';
import '../../providers/treatment_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_toast.dart';
import '../../widgets/mytimo_bottom_nav.dart';
import 'widgets/treatment_gradient_header.dart';

class EditTreatmentScreen extends StatefulWidget {
  final TreatmentPlan plan;

  const EditTreatmentScreen({super.key, required this.plan});

  @override
  State<EditTreatmentScreen> createState() => _EditTreatmentScreenState();
}

class _EditTreatmentScreenState extends State<EditTreatmentScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late DateTime _targetDate;
  bool _enableReminder = true;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 8, minute: 0);
  bool _isSaving = false;

  TreatmentStatus get _computedStatus =>
      TreatmentProvider.computeAutoStatus(widget.plan);

  bool get _isTargetOverdue {
    final effectiveTargetDate = _enableReminder
        ? DateTime(
            _targetDate.year,
            _targetDate.month,
            _targetDate.day,
            _reminderTime.hour,
            _reminderTime.minute,
          )
        : DateTime(_targetDate.year, _targetDate.month, _targetDate.day);
    return widget.plan
        .copyWith(targetDate: effectiveTargetDate, status: _computedStatus)
        .isOverdue;
  }

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.plan.diseaseName);
    _notesController = TextEditingController(text: widget.plan.notes);
    _targetDate = widget.plan.targetDate.toLocal();
    if (_targetDate.hour != 0 || _targetDate.minute != 0) {
      _reminderTime = TimeOfDay.fromDateTime(_targetDate);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agt', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${d.day} ${months[d.month]} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          const TreatmentGradientHeader(title: 'Ubah Rencana Rawat'),
          Expanded(
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel('Judul Rencana *'),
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
                          hintText: 'Judul rencana penanganan',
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
                    const SizedBox(height: 16),

                    _buildLabel('Target Selesai *'),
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

                    _buildLabel('Status Rencana (Otomatis)'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _computedStatus == TreatmentStatus.selesai
                                  ? Icons.check_circle_outline_rounded
                                  : (_isTargetOverdue
                                      ? Icons.warning_amber_rounded
                                      : Icons.flag_outlined),
                              color: _computedStatus == TreatmentStatus.selesai
                                  ? const Color(0xFF178401)
                                  : (_isTargetOverdue
                                      ? const Color(0xFFCC0000)
                                      : const Color(0xFF8E8E8E)),
                              size: 19,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _isTargetOverdue
                                    ? '${_computedStatus.label} (Terlambat • ${widget.plan.completedSteps}/${widget.plan.totalSteps} langkah)'
                                    : '${_computedStatus.label} (${widget.plan.completedSteps}/${widget.plan.totalSteps} langkah)',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _isTargetOverdue
                                      ? const Color(0xFFCC0000)
                                      : const Color(0xFF111827),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Catatan Pelaksanaan'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _notesController,
                        maxLines: 4,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.5,
                          color: Color(0xFF111827),
                        ),
                        decoration: const InputDecoration(
                          hintText:
                              'Tambahkan catatan pelaksanaan rencana penanganan...',
                          hintStyle: TextStyle(
                            fontFamily: 'Inter',
                            color: Color(0xFF8E8E8E),
                            fontSize: 13,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.all(16),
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
                                      : 'Perbarui Rencana Penanganan',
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
                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        border: Border.all(
                          color: const Color(0xFFFCA5A5),
                          width: 1.0,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _confirmDelete(context),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFFCC0000),
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Hapus Rencana Ini',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  color: Color(0xFFCC0000),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme:
              const ColorScheme.light(primary: AppColors.primaryGreen),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _targetDate = picked);
  }

  void _savePlan() {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final provider = context.read<TreatmentProvider>();
    final effectiveTargetDate = _enableReminder
        ? DateTime(
            _targetDate.year,
            _targetDate.month,
            _targetDate.day,
            _reminderTime.hour,
            _reminderTime.minute,
          )
        : DateTime(_targetDate.year, _targetDate.month, _targetDate.day);

    final updated = widget.plan.copyWith(
      diseaseName: _titleController.text.trim(),
      targetDate: effectiveTargetDate,
      status: _computedStatus,
      notes: _notesController.text.trim(),
    );
    final reminderAt = _enableReminder ? effectiveTargetDate : null;
    final ok = provider.updatePlan(
      updated,
      reminderAt: reminderAt,
      cancelReminder: !_enableReminder,
    );
    setState(() => _isSaving = false);
    if (!ok) {
      AppToast.showError(
        context,
        title: 'Gagal Memperbarui',
        subtitle: 'Data rencana penanganan tidak ditemukan.',
      );
      return;
    }

    AppToast.showSuccess(
      context,
      title: 'Rencana Diperbarui!',
      subtitle: 'Perubahan rencana penanganan telah disimpan.',
      duration: const Duration(milliseconds: 2200),
    );
    Navigator.pop(context);
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Rencana?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
            'Rencana penanganan ini akan dihapus permanen. Tindakan ini tidak dapat dibatalkan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final provider = context.read<TreatmentProvider>();
              final deleted = provider.deletePlan(widget.plan.id);
              Navigator.pop(context);
              if (!deleted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Rencana penanganan bawaan MyTimo tidak dapat dihapus',
                    ),
                    backgroundColor: Color(0xFFD97706),
                  ),
                );
                return;
              }
              Navigator.pop(context);
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Rencana berhasil dihapus'),
                  backgroundColor: AppColors.tomatoRed,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.tomatoRed,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Hapus',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}
