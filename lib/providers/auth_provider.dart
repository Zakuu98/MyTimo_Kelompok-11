import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/user_model.dart';

/// State management untuk autentikasi dan sesi pengguna MyTimo
class AuthProvider extends ChangeNotifier {
  UserModel? _currentUser;

  // Akun terdaftar di sistem lokal (dengan pre-seeded akun default Pak Budi)
  final Map<String, ({String name, String password})> _registeredAccounts = {
    'budi.santoso@gmail.com': (name: 'Pak Budi Santoso', password: 'KebunTomat123!'),
    'budi.petani@gmail.com': (name: 'Pak Budi', password: 'KebunTomat123!'),
  };

  final Map<String, ({String id, String farmLocation, String avatarPath})>
      _registeredUserMeta = {
    'budi.santoso@gmail.com': (
      id: 'usr_budi_01',
      farmLocation: 'Kebun Lembang 0.8 Ha',
      avatarPath: 'assets/images/farmer_avatar.webp',
    ),
    'budi.petani@gmail.com': (
      id: 'usr_budi_02',
      farmLocation: 'Kebun Lembang 0.8 Ha',
      avatarPath: 'assets/images/farmer_avatar.webp',
    ),
  };

  AuthProvider() {
    loadUsersFromDb();
  }

  /// Sinkronisasi akun pengguna dari tabel SQLite `users`.
  /// Aman di-skip di Web atau unit/widget test tanpa sqflite plugin.
  Future<void> loadUsersFromDb() async {
    if (kIsWeb) return;
    try {
      final rows = await DatabaseHelper.instance.queryAll(
        'users',
        orderBy: 'created_at ASC',
      );
      if (rows.isEmpty) {
        final now = DateTime.now().toIso8601String();
        for (final entry in _registeredAccounts.entries) {
          final meta = _registeredUserMeta[entry.key];
          await DatabaseHelper.instance.insert('users', {
            'id': meta?.id ?? 'usr_${entry.key.hashCode.abs()}',
            'name': entry.value.name,
            'email': entry.key,
            'password': entry.value.password,
            'farm_location': meta?.farmLocation ?? 'Kebun Lembang 0.8 Ha',
            'avatar_path': meta?.avatarPath ?? 'assets/images/farmer_avatar.webp',
            'created_at': now,
            'updated_at': now,
          });
        }
        return;
      }

      for (final row in rows) {
        final email = (row['email'] as String).trim().toLowerCase();
        _registeredAccounts[email] = (
          name: row['name'] as String,
          password: row['password'] as String,
        );
        _registeredUserMeta[email] = (
          id: row['id'] as String,
          farmLocation: (row['farm_location'] as String?) ?? 'Kebun Lembang 0.8 Ha',
          avatarPath:
              (row['avatar_path'] as String?) ?? 'assets/images/farmer_avatar.webp',
        );
      }
      notifyListeners();
    } catch (_) {
      // Fallback ke state in-memory saat berjalan di lingkungan test tanpa sqflite
    }
  }

  bool _isLoading = false;
  String? _errorMessage;
  bool _isPasswordObscured = true;

  UserModel? get currentUser => _currentUser;

  /// ID akun yang digunakan untuk isolasi data SQLite (dummy terpisah dari akun pribadi).
  String get activeStorageUserId =>
      _currentUser?.id ?? DatabaseHelper.demoUserId;

  /// Profil aktif yang selalu tersedia di UI (fallback ke dummy jika belum login)
  UserModel get activeProfile =>
      _currentUser ??
      const UserModel(
        id: 'usr_default',
        name: 'Pak Joko Santoso',
        email: 'joko.santoso@gmail.com',
        farmLocation: 'Kebun Lembang 0.8 Ha',
        avatarPath: 'assets/images/farmer_avatar.webp',
      );

  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isPasswordObscured => _isPasswordObscured;

  bool isEmailRegistered(String email) =>
      _registeredAccounts.containsKey(email.trim().toLowerCase());

  void togglePasswordVisibility() {
    _isPasswordObscured = !_isPasswordObscured;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Simulasi delay proses autentikasi lokal
    await Future.delayed(const Duration(milliseconds: 600));

    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail.isEmpty || password.isEmpty) {
      _errorMessage = 'Email dan Kata Sandi wajib diisi';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    if (!kIsWeb && !_registeredAccounts.containsKey(normalizedEmail)) {
      try {
        final rows = await DatabaseHelper.instance.queryWhere(
          'users',
          where: 'email = ?',
          whereArgs: [normalizedEmail],
        );
        if (rows.isNotEmpty) {
          final row = rows.first;
          _registeredAccounts[normalizedEmail] = (
            name: row['name'] as String,
            password: row['password'] as String,
          );
          _registeredUserMeta[normalizedEmail] = (
            id: row['id'] as String,
            farmLocation:
                (row['farm_location'] as String?) ?? 'Kebun Lembang 0.8 Ha',
            avatarPath: (row['avatar_path'] as String?) ??
                'assets/images/farmer_avatar.webp',
          );
        }
      } catch (_) {}
    }

    // Aturan: Harus sudah daftar baru bisa login
    if (!_registeredAccounts.containsKey(normalizedEmail)) {
      _errorMessage = 'Akun belum terdaftar, silakan daftar terlebih dahulu';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final account = _registeredAccounts[normalizedEmail]!;
    if (account.password != password) {
      _errorMessage = 'Kata sandi salah';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final meta = _registeredUserMeta[normalizedEmail];
    _currentUser = UserModel(
      id: meta?.id ?? 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: account.name,
      email: normalizedEmail,
      farmLocation: meta?.farmLocation ?? 'Kebun Lembang 0.8 Ha',
      avatarPath: meta?.avatarPath ?? 'assets/images/farmer_avatar.webp',
    );

    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<bool> register(String name, String email, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600));

    final normalizedEmail = email.trim().toLowerCase();

    if (name.trim().isEmpty || normalizedEmail.isEmpty || password.isEmpty) {
      _errorMessage = 'Semua field wajib diisi';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final newUserId = DateTime.now().millisecondsSinceEpoch.toString();
    final trimmedName = name.trim();

    // Simpan akun baru ke database lokal terdaftar
    _registeredAccounts[normalizedEmail] = (
      name: trimmedName,
      password: password,
    );
    _registeredUserMeta[normalizedEmail] = (
      id: newUserId,
      farmLocation: 'Kebun Tomat Mitra',
      avatarPath: 'assets/images/farmer_avatar.webp',
    );

    _currentUser = UserModel(
      id: newUserId,
      name: trimmedName,
      email: normalizedEmail,
      farmLocation: 'Kebun Tomat Mitra',
      avatarPath: 'assets/images/farmer_avatar.webp',
    );

    if (!kIsWeb) {
      try {
        final now = DateTime.now().toIso8601String();
        await DatabaseHelper.instance.insert('users', {
          'id': newUserId,
          'name': trimmedName,
          'email': normalizedEmail,
          'password': password,
          'farm_location': 'Kebun Tomat Mitra',
          'avatar_path': 'assets/images/farmer_avatar.webp',
          'created_at': now,
          'updated_at': now,
        });
      } catch (_) {}
    }

    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<bool> resetPassword(String newPassword, {String? email}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 600));

    final targetEmail = email?.trim().toLowerCase() ??
        _registeredAccounts.keys.firstOrNull ??
        'budi.santoso@gmail.com';

    if (_registeredAccounts.containsKey(targetEmail)) {
      final existing = _registeredAccounts[targetEmail]!;
      _registeredAccounts[targetEmail] = (
        name: existing.name,
        password: newPassword,
      );
    } else {
      _registeredAccounts[targetEmail] = (
        name: 'Pak Budi Santoso',
        password: newPassword,
      );
    }

    if (!kIsWeb) {
      try {
        final now = DateTime.now().toIso8601String();
        final rows = await DatabaseHelper.instance.queryWhere(
          'users',
          where: 'email = ?',
          whereArgs: [targetEmail],
        );
        if (rows.isNotEmpty) {
          await DatabaseHelper.instance.updateById(
            'users',
            rows.first['id'] as String,
            {
              'password': newPassword,
              'updated_at': now,
            },
          );
        } else {
          final userId = _registeredUserMeta[targetEmail]?.id ??
              'usr_${DateTime.now().millisecondsSinceEpoch}';
          await DatabaseHelper.instance.insert('users', {
            'id': userId,
            'name': _registeredAccounts[targetEmail]?.name ?? 'Pak Budi Santoso',
            'email': targetEmail,
            'password': newPassword,
            'farm_location': _registeredUserMeta[targetEmail]?.farmLocation ??
                'Kebun Lembang 0.8 Ha',
            'avatar_path': _registeredUserMeta[targetEmail]?.avatarPath ??
                'assets/images/farmer_avatar.webp',
            'created_at': now,
            'updated_at': now,
          });
        }
      } catch (_) {}
    }

    _isLoading = false;
    notifyListeners();
    return true;
  }

  /// Memperbarui data profil pengguna (state lokal; siap disambungkan ke SQLite/API)
  Future<bool> updateProfile({
    required String name,
    required String email,
    String? farmLocation,
    String? avatarPath,
    String? newPassword,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // TODO: Ganti simulasi delay dengan query UPDATE ke DatabaseHelper / API backend
    await Future.delayed(const Duration(milliseconds: 300));

    final trimmedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();

    if (trimmedName.isEmpty || normalizedEmail.isEmpty) {
      _errorMessage = 'Nama dan email wajib diisi';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final current = activeProfile;
    final oldEmail = current.email.trim().toLowerCase();
    final oldAccount = _registeredAccounts[oldEmail];
    final effectivePassword = (newPassword != null && newPassword.isNotEmpty)
        ? newPassword
        : (oldAccount?.password ?? 'KebunTomat123!');
    final effectiveFarmLocation = farmLocation?.trim().isNotEmpty == true
        ? farmLocation!.trim()
        : current.farmLocation;
    final effectiveAvatarPath = avatarPath ?? current.avatarPath;

    if (oldEmail != normalizedEmail) {
      _registeredAccounts.remove(oldEmail);
      _registeredUserMeta.remove(oldEmail);
    }
    _registeredAccounts[normalizedEmail] = (
      name: trimmedName,
      password: effectivePassword,
    );
    _registeredUserMeta[normalizedEmail] = (
      id: current.id,
      farmLocation: effectiveFarmLocation,
      avatarPath: effectiveAvatarPath,
    );

    _currentUser = current.copyWith(
      name: trimmedName,
      email: normalizedEmail,
      farmLocation: effectiveFarmLocation,
      avatarPath: effectiveAvatarPath,
    );

    if (!kIsWeb) {
      try {
        final now = DateTime.now().toIso8601String();
        final byId = await DatabaseHelper.instance.queryWhere(
          'users',
          where: 'id = ?',
          whereArgs: [current.id],
        );
        final payload = {
          'name': trimmedName,
          'email': normalizedEmail,
          'password': effectivePassword,
          'farm_location': effectiveFarmLocation,
          'avatar_path': effectiveAvatarPath,
          'updated_at': now,
        };
        if (byId.isNotEmpty) {
          await DatabaseHelper.instance.updateById('users', current.id, payload);
        } else {
          await DatabaseHelper.instance.insert('users', {
            'id': current.id,
            ...payload,
            'created_at': now,
          });
        }
      } catch (_) {}
    }

    _isLoading = false;
    notifyListeners();
    return true;
  }

  void logout() {
    _currentUser = null;
    notifyListeners();
  }
}
