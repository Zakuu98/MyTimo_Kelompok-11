import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../providers/plant_provider.dart';
import '../screens/plant_list/add_plant_screen.dart';
import '../screens/scan/photo_preview_screen.dart';

/// Helper terpusat untuk validasi tanaman terdaftar dan permintaan izin kamera
/// sebelum melakukan pemindaian daun tomat.
class ScanAccessHelper {
  ScanAccessHelper._();

  /// Memastikan pengguna sudah mendaftarkan minimal 1 tanaman sebelum memindai.
  static Future<bool> ensurePlantRegistered(BuildContext context) async {
    PlantProvider? plantProvider;
    try {
      plantProvider = context.read<PlantProvider>();
    } catch (_) {}

    if (plantProvider != null && plantProvider.plants.isEmpty) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.eco_outlined, color: Color(0xFF178401)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Belum Ada Tanaman Terdaftar',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            'Anda harus mendaftarkan minimal 1 tanaman terlebih dahulu sebelum melakukan pemindaian daun tomat.',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              height: 1.45,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF178401),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddPlantScreen()),
                );
              },
              child: const Text('Daftar Tanaman'),
            ),
          ],
        ),
      );
      return false;
    }
    return true;
  }

  /// Meminta izin akses kamera terlebih dahulu; jika diizinkan langsung membuka kamera.
  static Future<bool> requestCameraPermission(BuildContext context) async {
    if (kIsWeb) return true;
    try {
      var status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }
      if (status.isGranted) return true;
      if (!context.mounted) return false;

      if (status.isPermanentlyDenied) {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.no_photography_outlined, color: Color(0xFFD97706)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Izin Kamera Ditolak Permanen',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: const Text(
              'Akses kamera ditolak secara permanen. Aktifkan izin kamera melalui Pengaturan aplikasi agar dapat memindai daun tomat.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 13, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF178401),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  openAppSettings();
                },
                child: const Text('Buka Pengaturan'),
              ),
            ],
          ),
        );
      } else {
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.camera_alt_outlined, color: Color(0xFFD97706)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Izin Kamera Diperlukan',
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
            content: const Text(
              'Izin akses kamera ditolak. Izinkan akses kamera untuk mengambil foto daun tomat secara langsung.',
              style: TextStyle(fontFamily: 'Inter', fontSize: 13, height: 1.45),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Mengerti'),
              ),
            ],
          ),
        );
      }
      return false;
    } on MissingPluginException {
      // Fallback di lingkungan unit/widget test tanpa plugin native
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Alur lengkap tombol Pindai via Kamera:
  /// 1) Validasi tanaman terdaftar -> 2) Minta izin kamera -> 3) Buka kamera -> 4) Preview & Diagnosis AI.
  static Future<bool> launchCameraScan(
    BuildContext context, {
    String? plantName,
  }) async {
    if (!await ensurePlantRegistered(context)) return false;
    if (!context.mounted) return false;
    if (!await requestCameraPermission(context)) return false;
    if (!context.mounted) return false;

    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null || !context.mounted) return false;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PhotoPreviewScreen(
            imagePath: file.path,
            plantName: plantName,
          ),
        ),
      );
      return saved == true;
    } catch (e) {
      if (!context.mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka kamera: $e')),
      );
      return false;
    }
  }

  /// Alur pilih foto dari galeri setelah validasi tanaman terdaftar.
  static Future<bool> launchGalleryScan(
    BuildContext context, {
    String? plantName,
  }) async {
    if (!await ensurePlantRegistered(context)) return false;
    if (!context.mounted) return false;

    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null || !context.mounted) return false;
      final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PhotoPreviewScreen(
            imagePath: file.path,
            plantName: plantName,
          ),
        ),
      );
      return saved == true;
    } catch (e) {
      if (!context.mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka galeri: $e')),
      );
      return false;
    }
  }
}
