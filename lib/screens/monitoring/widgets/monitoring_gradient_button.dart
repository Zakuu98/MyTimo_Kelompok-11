import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../monitoring_constants.dart';

/// Tombol penuh lebar bergradien hijau horizontal dengan sudut membulat (20px)
/// yang dipakai bersama pada bar mode pilih Timeline (Halaman 28)
/// dan tombol "Simpan ke Rekap Perkembangan" (Halaman 29_Perbandingan).
///
/// Ketika [onPressed] bernilai `null`, tombol berubah menjadi abu-abu pekat
/// tanpa bayangan dan tidak dapat ditekan.
class MonitoringGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final double height;
  final BorderRadius borderRadius;
  final double fontSize;

  const MonitoringGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.leadingIcon,
    this.trailingIcon,
    this.height = AppSizes.buttonHeight,
    this.borderRadius = AppSizes.roundedXL,
    this.fontSize = MonitoringConstants.compareButtonFontSize,
  });

  @override
  Widget build(BuildContext context) {
    final isEnabled = onPressed != null;

    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: isEnabled ? MonitoringConstants.compareButtonGradient : null,
        color: isEnabled ? null : MonitoringConstants.compareButtonDisabledBg,
        borderRadius: borderRadius,
        boxShadow: isEnabled ? MonitoringConstants.compareButtonShadow : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: AppSizes.iconSizeSmall, color: AppColors.textWhite),
                  const SizedBox(width: AppSizes.p8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: fontSize,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textWhite,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: AppSizes.p8),
                  Icon(trailingIcon, size: AppSizes.iconSizeSmall, color: AppColors.textWhite),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
