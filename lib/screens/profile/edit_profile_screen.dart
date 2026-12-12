import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_snackbar.dart';
import '../../widgets/app_toast.dart';

/// Halaman Edit Profil Pengguna MyTimo
/// Mendukung perubahan foto profil (state lokal/preset), nama, email, lokasi, dan password.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _locationController;
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  late String _selectedAvatarPath;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  static const List<({String label, String path})> _avatarPresets = [
    (label: 'Foto Petani', path: 'assets/images/farmer_avatar.webp'),
    (label: 'Kebun Tomat', path: 'assets/images/hero_tomatoes.webp'),
    (label: 'Daun Tomat', path: 'assets/custom_assets/images/jamur_septoria.png'),
    (label: 'Ikon Default', path: ''),
  ];

  @override
  void initState() {
    super.initState();
    final user = context.read<AuthProvider>().activeProfile;
    _nameController = TextEditingController(text: user.name);
    _emailController = TextEditingController(text: user.email);
    _locationController = TextEditingController(text: user.farmLocation);
    _selectedAvatarPath = user.avatarPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showAvatarPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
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
                const Text(
                  'Pilih Foto Profil',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih avatar sementara (mode frontend lokal)',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceEvenly,
                    spacing: 12,
                    runSpacing: 14,
                    children: _avatarPresets.map((preset) {
                      final isSelected = _selectedAvatarPath == preset.path;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedAvatarPath = preset.path;
                          });
                          Navigator.pop(ctx);
                        },
                        child: SizedBox(
                          width: 72,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 62,
                                height: 62,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFEAF9E7),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF178401)
                                        : const Color(0xFFE2E8F0),
                                    width: isSelected ? 3 : 1.5,
                                  ),
                                ),
                                child: ClipOval(
                                  child: _buildAvatarWidget(preset.path,
                                      iconSize: 28),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                preset.label,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xFF178401)
                                      : const Color(0xFF6B7280),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final authProvider = context.read<AuthProvider>();
    final newPassword = _passwordController.text.trim();

    final success = await authProvider.updateProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      farmLocation: _locationController.text.trim(),
      avatarPath: _selectedAvatarPath,
      newPassword: newPassword.isNotEmpty ? newPassword : null,
    );

    if (!mounted) return;

    if (success) {
      AppToast.showSuccess(
        context,
        title: 'Profil Diperbarui!',
        subtitle: 'Perubahan data profil Anda berhasil disimpan.',
        duration: const Duration(milliseconds: 2500),
      );
      Navigator.of(context).pop(true);
    } else if (authProvider.errorMessage != null) {
      AppSnackBar.showError(context, authProvider.errorMessage!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.watch<AuthProvider>().isLoading;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          // Header Gradient Hijau Konsisten
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF599151),
                  Color(0xFF2C961B),
                  Color(0xFF6FBD5F),
                ],
                stops: [0.0, 0.55, 1.0],
              ),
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
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).maybePop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        color: Colors.transparent,
                        alignment: Alignment.centerLeft,
                        child: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Edit Profil',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Form Body
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Avatar Picker
                    Center(
                      child: GestureDetector(
                        onTap: _showAvatarPickerSheet,
                        child: Column(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 92,
                                  height: 92,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: const Color(0xFFEAF9E7),
                                    border: Border.all(
                                      color: const Color(0xFF389D33),
                                      width: 2.5,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: _buildAvatarWidget(
                                      _selectedAvatarPath,
                                      iconSize: 44,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF178401),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt_rounded,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Ubah Foto Profil',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF178401),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // Nama Lengkap *
                    _buildFieldLabel('Nama Lengkap *'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Nama lengkap wajib diisi';
                          }
                          return null;
                        },
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Masukkan nama lengkap',
                          icon: Icons.person_outline_rounded,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Email *
                    _buildFieldLabel('Email *'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        validator: (val) {
                          final trimmed = val?.trim() ?? '';
                          if (trimmed.isEmpty) {
                            return 'Email wajib diisi';
                          }
                          if (!trimmed.toLowerCase().endsWith('@gmail.com') ||
                              !trimmed.contains('@')) {
                            return 'Email harus menggunakan @gmail.com';
                          }
                          return null;
                        },
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        decoration: _inputDecoration(
                          hint: 'contoh@gmail.com',
                          icon: Icons.email_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Lokasi Kebun
                    _buildFieldLabel('Lokasi Kebun'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _locationController,
                        textInputAction: TextInputAction.next,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Contoh: Kebun Lembang 0.8 Ha',
                          icon: Icons.location_on_outlined,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kata Sandi Baru (Opsional)
                    _buildFieldLabel('Kata Sandi Baru (Opsional)'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        validator: (val) {
                          if (val == null || val.isEmpty) return null;
                          if (val.length < 8) {
                            return 'Minimal 8 karakter';
                          }
                          final hasUpper = RegExp(r'[A-Z]').hasMatch(val);
                          final hasLower = RegExp(r'[a-z]').hasMatch(val);
                          final hasSymbol = RegExp(
                            r'[!@#$%^&*(),.?":{}|<>_\-+=/\\;\[\]~`]',
                          ).hasMatch(val);
                          if (!hasUpper || !hasLower || !hasSymbol) {
                            return 'Harus ada huruf besar, kecil, dan simbol';
                          }
                          return null;
                        },
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Kosongkan jika tidak ingin mengubah',
                          icon: Icons.lock_outline_rounded,
                          suffix: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: const Color(0xFF8E8E8E),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Konfirmasi Kata Sandi Baru
                    _buildFieldLabel('Konfirmasi Kata Sandi Baru'),
                    const SizedBox(height: 8),
                    _buildInputContainer(
                      child: TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        validator: (val) {
                          final pass = _passwordController.text;
                          if (pass.isNotEmpty && val != pass) {
                            return 'Konfirmasi kata sandi tidak cocok';
                          }
                          return null;
                        },
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: Colors.black,
                        ),
                        decoration: _inputDecoration(
                          hint: 'Ulangi kata sandi baru',
                          icon: Icons.lock_reset_rounded,
                          suffix: IconButton(
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: const Color(0xFF8E8E8E),
                            ),
                            onPressed: () {
                              setState(() {
                                _obscureConfirm = !_obscureConfirm;
                              });
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),

                    // Tombol Simpan Perubahan
                    Container(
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
                          onTap: isLoading ? null : _handleSave,
                          child: Center(
                            child: isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text(
                                    'Simpan Perubahan',
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                          ),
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
    );
  }

  Widget _buildAvatarWidget(String path, {required double iconSize}) {
    if (path.isNotEmpty && path.startsWith('assets/')) {
      return Image.asset(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.person_rounded,
          size: iconSize,
          color: const Color(0xFF178401),
        ),
      );
    }
    return Icon(
      Icons.person_rounded,
      size: iconSize,
      color: const Color(0xFF178401),
    );
  }

  Widget _buildFieldLabel(String text) {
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

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        color: Color(0xFF8E8E8E),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      prefixIcon: Icon(icon, size: 18, color: const Color(0xFF8E8E8E)),
      suffixIcon: suffix,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFDF4B2C), width: 1.0),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFDF4B2C), width: 1.0),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFDF4B2C), width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD91C1C), width: 1.2),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD91C1C), width: 1.5),
      ),
    );
  }
}
