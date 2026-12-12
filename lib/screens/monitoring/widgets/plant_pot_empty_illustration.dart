import 'package:flutter/material.dart';
import '../monitoring_constants.dart';

/// Ilustrasi Pot Tanaman dengan Tunas untuk kondisi Empty State
/// Mengikuti spesifikasi visual dan warna Figma di [MonitoringConstants]:
/// - Bayangan bawah: potGroundShadow
/// - Pot terakota: potBody, potShadow, potRim, potSoil
/// - Tunas: primaryActionGreen, sproutLightGreen
///
/// TODO: Dapat digantikan dengan `SvgPicture.asset('assets/images/illustration_empty_plant.svg')`
/// jika aset SVG resmi sudah diekspor dari Figma.
class PlantPotEmptyIllustration extends StatelessWidget {
  final double width;
  final double height;

  const PlantPotEmptyIllustration({
    super.key,
    this.width = 90.0,
    this.height = 90.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        size: Size(width, height),
        painter: _PlantPotPainter(),
      ),
    );
  }
}

class _PlantPotPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Bayangan dasar lantai (soft ellipse di bawah pot)
    final shadowPaint = Paint()
      ..color = MonitoringConstants.potGroundShadow
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.93),
        width: w * 0.85,
        height: h * 0.12,
      ),
      shadowPaint,
    );

    // 2. Badan Pot (Trapezoid: lebar atas ~0.65w, lebar bawah ~0.50w)
    final potPath = Path();
    final potTopY = h * 0.58;
    final potBottomY = h * 0.90;
    final potTopLeftX = w * 0.24;
    final potTopRightX = w * 0.76;
    final potBottomLeftX = w * 0.31;
    final potBottomRightX = w * 0.69;

    potPath.moveTo(potTopLeftX, potTopY);
    potPath.lineTo(potTopRightX, potTopY);
    potPath.lineTo(potBottomRightX, potBottomY);
    potPath.lineTo(potBottomLeftX, potBottomY);
    potPath.close();

    final potPaint = Paint()
      ..color = MonitoringConstants.potBody
      ..style = PaintingStyle.fill;
    canvas.drawPath(potPath, potPaint);

    // Sisi bayangan pot (sebelah kanan lebih gelap potShadow dengan opacity)
    final potShadowPath = Path();
    potShadowPath.moveTo(w * 0.50, potTopY);
    potShadowPath.lineTo(potTopRightX, potTopY);
    potShadowPath.lineTo(potBottomRightX, potBottomY);
    potShadowPath.lineTo(w * 0.50, potBottomY);
    potShadowPath.close();

    final potShadowPaint = Paint()
      ..color = MonitoringConstants.potShadow.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawPath(potShadowPath, potShadowPaint);

    // 3. Bibir Pot (Rim atas: rounded rectangle potRim dengan border potShadow)
    final rimRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(w * 0.5, potTopY),
        width: w * 0.60,
        height: h * 0.08,
      ),
      const Radius.circular(5.0),
    );
    final rimPaint = Paint()
      ..color = MonitoringConstants.potRim
      ..style = PaintingStyle.fill;
    final rimBorderPaint = Paint()
      ..color = MonitoringConstants.potShadow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawRRect(rimRect, rimPaint);
    canvas.drawRRect(rimRect, rimBorderPaint);

    // 4. Tanah di dalam pot (oval gelap potSoil)
    final soilPaint = Paint()
      ..color = MonitoringConstants.potSoil
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, potTopY - 1),
        width: w * 0.48,
        height: h * 0.045,
      ),
      soilPaint,
    );

    // 5. Batang Tunas Melengkung Putus-Putus (Dashed stem primaryActionGreen)
    final stemPaint = Paint()
      ..color = MonitoringConstants.primaryActionGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final points = [
      Offset(w * 0.50, potTopY - 2),
      Offset(w * 0.49, h * 0.50),
      Offset(w * 0.47, h * 0.44),
      Offset(w * 0.48, h * 0.37),
      Offset(w * 0.52, h * 0.32),
      Offset(w * 0.50, h * 0.27),
    ];

    for (int i = 0; i < points.length - 1; i++) {
      final p1 = points[i];
      final p2 = points[i + 1];
      canvas.drawLine(p1, Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2), stemPaint);
    }

    // 6. Daun Kiri (primaryActionGreen, hijau tua)
    final leftLeafPath = Path();
    leftLeafPath.moveTo(w * 0.48, h * 0.34);
    leftLeafPath.quadraticBezierTo(w * 0.38, h * 0.30, w * 0.40, h * 0.24);
    leftLeafPath.quadraticBezierTo(w * 0.47, h * 0.28, w * 0.48, h * 0.34);
    leftLeafPath.close();

    final leafLeftPaint = Paint()
      ..color = MonitoringConstants.primaryActionGreen
      ..style = PaintingStyle.fill;
    canvas.drawPath(leftLeafPath, leafLeftPaint);

    // 7. Daun Kanan (sproutLightGreen, hijau muda)
    final rightLeafPath = Path();
    rightLeafPath.moveTo(w * 0.51, h * 0.30);
    rightLeafPath.quadraticBezierTo(w * 0.62, h * 0.26, w * 0.60, h * 0.20);
    rightLeafPath.quadraticBezierTo(w * 0.52, h * 0.24, w * 0.51, h * 0.30);
    rightLeafPath.close();

    final leafRightPaint = Paint()
      ..color = MonitoringConstants.sproutLightGreen
      ..style = PaintingStyle.fill;
    canvas.drawPath(rightLeafPath, leafRightPaint);

    // 8. Kilau / Sparkle aksen tunas (bintang/cross kecil di atas daun)
    final sparklePaint = Paint()
      ..color = MonitoringConstants.sproutLightGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    const s1x = 0.64;
    const s1y = 0.16;
    canvas.drawLine(Offset(w * (s1x - 0.025), h * s1y), Offset(w * (s1x + 0.025), h * s1y), sparklePaint);
    canvas.drawLine(Offset(w * s1x, h * (s1y - 0.025)), Offset(w * s1x, h * (s1y + 0.025)), sparklePaint);

    final sparkleLeftPaint = Paint()
      ..color = MonitoringConstants.primaryActionGreen
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const s2x = 0.36;
    const s2y = 0.20;
    canvas.drawLine(Offset(w * (s2x - 0.02), h * s2y), Offset(w * (s2x + 0.02), h * s2y), sparkleLeftPaint);
    canvas.drawLine(Offset(w * s2x, h * (s2y - 0.02)), Offset(w * s2x, h * (s2y + 0.02)), sparkleLeftPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
