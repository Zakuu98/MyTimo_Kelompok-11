import 'package:flutter/material.dart';
import 'app_toast.dart';

class AppSnackBar {
  AppSnackBar._();

  static void showSuccess(BuildContext context, String message) {
    AppToast.showSuccess(
      context,
      title: 'Berhasil',
      subtitle: message,
      duration: const Duration(seconds: 2),
    );
  }

  static void showError(BuildContext context, String message) {
    AppToast.showError(
      context,
      title: 'Gagal',
      subtitle: message,
      duration: const Duration(seconds: 3),
    );
  }
}
