import 'package:flutter/material.dart';
import 'app_toast.dart';

/// Reusable Centered Pop-up Notification helper
class AppSnackBar {
  AppSnackBar._();

  /// Tampilkan pop-up sukses di tengah layar (Hijau)
  static void showSuccess(BuildContext context, String message) {
    AppToast.showSuccess(
      context,
      title: 'Berhasil',
      subtitle: message,
      duration: const Duration(seconds: 2),
    );
  }

  /// Tampilkan pop-up kesalahan di tengah layar (Merah)
  static void showError(BuildContext context, String message) {
    AppToast.showError(
      context,
      title: 'Gagal',
      subtitle: message,
      duration: const Duration(seconds: 3),
    );
  }
}
