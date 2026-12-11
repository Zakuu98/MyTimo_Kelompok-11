import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../models/monitoring_record_models.dart';
import '../monitoring_constants.dart';
import 'monitoring_date_helper.dart';

/// Dialog konfirmasi penghapusan catatan Monitoring Record (Halaman 31).
///
/// Menampilkan lingkaran ikon tempat sampah menonjol bergradien merah-oranye,
/// tanggal lengkap [MonitoringDateHelper.formatLongDate], pencegahan ketuk ganda
/// saat menghapus, indikator loading singkat, dan pesan error apabila gagal.
class DeleteRecordDialog extends StatefulWidget {
  final MonitoringRecord record;

  /// Callback asinkron yang menjalankan penghapusan pada repository.
  /// Apabila melempar error, dialog tetap terbuka dan menampilkan pesan gagal.
  final Future<void> Function() onConfirmDelete;

  const DeleteRecordDialog({
    super.key,
    required this.record,
    required this.onConfirmDelete,
  });

  @override
  State<DeleteRecordDialog> createState() => _DeleteRecordDialogState();
}

class _DeleteRecordDialogState extends State<DeleteRecordDialog> {
  bool _isDeleting = false;
  String? _errorMessage;

  Future<void> _handleDeletePressed() async {
    if (_isDeleting) return;

    setState(() {
      _isDeleting = true;
      _errorMessage = null;
    });

    try {
      await widget.onConfirmDelete();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Gagal menghapus record. Coba lagi.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fullDateText = MonitoringDateHelper.formatLongDate(widget.record.date);
    const outerSize = MonitoringConstants.deleteDialogFabOuterSize;
    const innerSize = MonitoringConstants.deleteDialogFabInnerSize;

    return PopScope(
      canPop: !_isDeleting,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            // Kontainer utama dialog
            Padding(
              padding: const EdgeInsets.only(top: outerSize / 2),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: MonitoringConstants.screenBackground,
                  borderRadius: BorderRadius.circular(
                    MonitoringConstants.deleteDialogRadius,
                  ),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSizes.p20,
                    (outerSize / 2) + AppSizes.p16,
                    AppSizes.p20,
                    AppSizes.p24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Hapus Record Monitoring?',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 20.0,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                          color: Colors.black,
                        ),
                      ),

                      const SizedBox(height: AppSizes.p10),

                      const Text(
                        'Apakah kamu yakin ingin menghapus record monitoring tanggal',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.0,
                          height: 1.35,
                          color: Color(0xFF7E7E7E),
                        ),
                      ),

                      const SizedBox(height: AppSizes.p12),

                      // Pil putih tanggal lengkap
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.p16,
                            vertical: AppSizes.p8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(
                              MonitoringConstants.deleteDialogButtonRadius,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color.fromRGBO(0, 0, 0, 0.10),
                                offset: Offset(0, 2),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 17.0,
                                color: MonitoringConstants.deleteDialogDateText,
                              ),
                              const SizedBox(width: AppSizes.p6),
                              Flexible(
                                child: Text(
                                  fullDateText,
                                  style: const TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 15.0,
                                    fontWeight: FontWeight.w700,
                                    color: MonitoringConstants.deleteDialogDateText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSizes.p12),

                      const Text(
                        'Data yang dihapus tidak dapat dikembalikan.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13.0,
                          height: 1.35,
                          color: Color(0xFF7E7E7E),
                        ),
                      ),

                      if (_errorMessage != null) ...[
                        const SizedBox(height: AppSizes.p12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSizes.p12,
                            vertical: AppSizes.p8,
                          ),
                          decoration: BoxDecoration(
                            color: MonitoringConstants.trendWorsenedBg,
                            borderRadius: BorderRadius.circular(AppSizes.radiusM),
                          ),
                          child: Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12.0,
                              fontWeight: FontWeight.w600,
                              color: MonitoringConstants.trendWorsenedText,
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: AppSizes.p20),

                      // Tombol "Batal" dan "Hapus"
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isDeleting
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(
                                  0,
                                  MonitoringConstants.deleteDialogButtonHeight,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    MonitoringConstants.deleteDialogButtonRadius,
                                  ),
                                ),
                                side: const BorderSide(
                                  color: MonitoringConstants.emptyCardBorder,
                                  width: 1.0,
                                ),
                                backgroundColor: AppColors.surface,
                                foregroundColor: Colors.black,
                              ),
                              child: const Text(
                                'Batal',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13.0,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSizes.p12),
                          Expanded(
                            child: _buildConfirmDeleteButton(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Lingkaran ikon tempat sampah merah-oranye di tengah atas
            Positioned(
              top: 0,
              child: Container(
                width: outerSize,
                height: outerSize,
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color.fromRGBO(0, 0, 0, 0.18),
                      offset: Offset(0, 4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Container(
                  width: innerSize,
                  height: innerSize,
                  decoration: const BoxDecoration(
                    gradient: MonitoringConstants.scanButtonGradient,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.textWhite,
                    size: 24.0,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfirmDeleteButton() {
    final radius = BorderRadius.circular(
      MonitoringConstants.deleteDialogButtonRadius,
    );

    return Container(
      height: MonitoringConstants.deleteDialogButtonHeight,
      decoration: BoxDecoration(
        gradient: MonitoringConstants.deleteConfirmGradient,
        borderRadius: radius,
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(217, 28, 28, 0.20),
            offset: Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: _isDeleting ? null : _handleDeletePressed,
          borderRadius: radius,
          child: Center(
            child: _isDeleting
                ? const SizedBox(
                    width: 18.0,
                    height: 18.0,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: AppColors.textWhite,
                    ),
                  )
                : const Text(
                    'Hapus',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textWhite,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
