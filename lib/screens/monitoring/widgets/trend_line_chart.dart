import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../models/statistics_models.dart';
import '../monitoring_constants.dart';
import 'monitoring_date_helper.dart';

/// Grafik garis berarea tanpa package eksternal untuk menampilkan
/// persentase pemeriksaan sehat per bucket waktu (0% sampai 100%) menggunakan [CustomPainter].
///
/// Aturan visual & interaksi:
/// - Bucket dengan `total == 0` tidak digambar titik dan memutus garis.
/// - Titik berdiri sendiri tetap digambar sebagai titik.
/// - Titik paling kanan yang berdata diisi hijau penuh; titik lainnya putih berbingkai hijau;
///   titik terpilih diperbesar.
/// - Mengetuk area grafik memilih bucket terdekat berdasarkan posisi x
///   (lebar kolom ketuk >= 40 px) termasuk bucket kosong.
class TrendLineChart extends StatelessWidget {
  final List<TrendBucket> buckets;
  final int? selectedBucketIndex;
  final void Function(int index, TrendBucket bucket)? onBucketTap;

  const TrendLineChart({
    super.key,
    required this.buckets,
    this.selectedBucketIndex,
    this.onBucketTap,
  });

  static const double _plotTopPadding = 10.0;
  static const double _plotBottomPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    if (buckets.isEmpty) {
      return const SizedBox(
        height: MonitoringConstants.trendChartPlotHeight +
            MonitoringConstants.trendChartXAxisHeight,
        child: Center(
          child: Text(
            'Belum ada data grafik',
            style: TextStyle(fontSize: 12.0, color: AppColors.textSecondary),
          ),
        ),
      );
    }

    const plotHeight = MonitoringConstants.trendChartPlotHeight;
    const xAxisHeight = MonitoringConstants.trendChartXAxisHeight;
    const totalChartHeight = plotHeight + xAxisHeight;

    return SizedBox(
      height: totalChartHeight,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Sumbu Y (100%, 50%, 0%) di kiri
          _buildYAxisLabels(plotHeight),

          const SizedBox(width: 6.0),

          // Area Plot + Sumbu X
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availableWidth = constraints.maxWidth;
                final naturalColWidth = availableWidth / buckets.length;
                final needsScroll =
                    naturalColWidth < MonitoringConstants.trendChartMinColumnWidth;
                final colWidth = needsScroll
                    ? MonitoringConstants.trendChartMinColumnWidth
                    : naturalColWidth;
                final canvasWidth = colWidth * buckets.length;

                final showAlternatingLabels = buckets.length > 6;

                final chartContent = SizedBox(
                  width: canvasWidth,
                  height: totalChartHeight,
                  child: Stack(
                    children: [
                      // 1. Canvas Garis + Area + Label Sumbu X
                      Column(
                        children: [
                          CustomPaint(
                            size: Size(canvasWidth, plotHeight),
                            painter: _TrendLinePainter(
                              buckets: buckets,
                              colWidth: colWidth,
                              selectedBucketIndex: selectedBucketIndex,
                              topPadding: _plotTopPadding,
                              bottomPadding: _plotBottomPadding,
                            ),
                          ),
                          SizedBox(
                            height: xAxisHeight,
                            child: Row(
                              children: [
                                for (int i = 0; i < buckets.length; i++)
                                  SizedBox(
                                    width: colWidth,
                                    child: _buildXAxisCell(
                                      buckets[i],
                                      showDate: !showAlternatingLabels || i.isEven,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      // 2. Kolom ketuk responsif (masing-masing >= 40 px lebar, mencakup bucket kosong)
                      Row(
                        children: [
                          for (int i = 0; i < buckets.length; i++)
                            GestureDetector(
                              key: Key('trend_bucket_${buckets[i].start.toIso8601String()}'),
                              behavior: HitTestBehavior.opaque,
                              onTap: () => onBucketTap?.call(i, buckets[i]),
                              child: SizedBox(
                                width: colWidth,
                                height: totalChartHeight,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );

                if (needsScroll) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: chartContent,
                  );
                }
                return chartContent;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYAxisLabels(double plotHeight) {
    final drawableHeight = plotHeight - _plotTopPadding - _plotBottomPadding;
    const labelStyle = TextStyle(
      fontFamily: 'Inter',
      fontSize: 10.0,
      fontWeight: FontWeight.w500,
      color: MonitoringConstants.plantLabelColor,
    );

    return SizedBox(
      width: MonitoringConstants.trendChartYAxisWidth,
      height: plotHeight,
      child: Stack(
        children: [
          Positioned(
            top: _plotTopPadding - 6.0,
            right: 0,
            child: const Text('100%', style: labelStyle),
          ),
          Positioned(
            top: _plotTopPadding + (drawableHeight * 0.5) - 6.0,
            right: 0,
            child: const Text('50%', style: labelStyle),
          ),
          Positioned(
            top: _plotTopPadding + drawableHeight - 6.0,
            right: 0,
            child: const Text('0%', style: labelStyle),
          ),
        ],
      ),
    );
  }

  Widget _buildXAxisCell(TrendBucket bucket, {required bool showDate}) {
    final dateText = showDate ? MonitoringDateHelper.formatDayMonth(bucket.start) : '';
    final countText = 'n=${bucket.total}';

    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        SizedBox(
          height: 15.0,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              dateText,
              maxLines: 1,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10.0,
                fontWeight: FontWeight.w600,
                color: MonitoringConstants.plantLabelColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 1.0),
        Text(
          countText,
          maxLines: 1,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 9.0,
            fontWeight: bucket.total > 0 ? FontWeight.w600 : FontWeight.w400,
            color: bucket.total > 0
                ? AppColors.textSecondary
                : MonitoringConstants.plantLabelColor,
          ),
        ),
      ],
    );
  }
}

class _TrendLinePainter extends CustomPainter {
  final List<TrendBucket> buckets;
  final double colWidth;
  final int? selectedBucketIndex;
  final double topPadding;
  final double bottomPadding;

  const _TrendLinePainter({
    required this.buckets,
    required this.colWidth,
    required this.selectedBucketIndex,
    required this.topPadding,
    required this.bottomPadding,
  });

  double _xForIndex(int index) => (index + 0.5) * colWidth;

  double _yForRatio(double ratio, double drawableHeight) {
    final clamped = ratio.clamp(0.0, 1.0);
    return topPadding + (1.0 - clamped) * drawableHeight;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final drawableHeight = size.height - topPadding - bottomPadding;
    if (drawableHeight <= 0 || buckets.isEmpty) return;

    // 1. Garis bantu tipis horizontal di 100%, 50%, 0%
    final gridPaint = Paint()
      ..color = MonitoringConstants.trendGridLineColor
      ..strokeWidth = MonitoringConstants.trendGridStrokeWidth
      ..style = PaintingStyle.stroke;

    for (final ratio in const [1.0, 0.5, 0.0]) {
      final y = _yForRatio(ratio, drawableHeight);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final yZero = _yForRatio(0.0, drawableHeight);

    // 2. Bangun segmen garis terputus apabila ada bucket kosong (total == 0)
    final segments = buildLineSegments(buckets);
    final linePaint = Paint()
      ..color = MonitoringConstants.trendLineColor
      ..strokeWidth = MonitoringConstants.trendLineStrokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final areaRect = Rect.fromLTWH(0, topPadding, size.width, drawableHeight);
    final areaPaint = Paint()
      ..shader = MonitoringConstants.trendAreaFillGradient.createShader(areaRect)
      ..style = PaintingStyle.fill;

    for (final segment in segments) {
      if (segment.length < 2) continue;

      final linePath = Path();
      final areaPath = Path();

      final firstIdx = segment.first;
      final firstPt = Offset(
        _xForIndex(firstIdx),
        _yForRatio(buckets[firstIdx].healthyRatio!, drawableHeight),
      );
      linePath.moveTo(firstPt.dx, firstPt.dy);
      areaPath.moveTo(firstPt.dx, yZero);
      areaPath.lineTo(firstPt.dx, firstPt.dy);

      for (int s = 1; s < segment.length; s++) {
        final prevIdx = segment[s - 1];
        final currIdx = segment[s];
        final prevPt = Offset(
          _xForIndex(prevIdx),
          _yForRatio(buckets[prevIdx].healthyRatio!, drawableHeight),
        );
        final currPt = Offset(
          _xForIndex(currIdx),
          _yForRatio(buckets[currIdx].healthyRatio!, drawableHeight),
        );

        // Tangens horizontal agar kurva halus & tidak melewati batas 0%..100%
        final midX = (prevPt.dx + currPt.dx) / 2.0;
        linePath.cubicTo(midX, prevPt.dy, midX, currPt.dy, currPt.dx, currPt.dy);
        areaPath.cubicTo(midX, prevPt.dy, midX, currPt.dy, currPt.dx, currPt.dy);
      }

      final lastIdx = segment.last;
      final lastPt = Offset(
        _xForIndex(lastIdx),
        _yForRatio(buckets[lastIdx].healthyRatio!, drawableHeight),
      );
      areaPath.lineTo(lastPt.dx, yZero);
      areaPath.close();

      canvas.drawPath(areaPath, areaPaint);
      canvas.drawPath(linePath, linePaint);
    }

    // 3. Gambar titik data pada setiap bucket dengan total > 0 (termasuk titik berdiri sendiri)
    final rightmostDataIndex = buckets.lastIndexWhere((b) => b.total > 0);
    final whiteFillPaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.fill;
    final greenFillPaint = Paint()
      ..color = MonitoringConstants.trendLineColor
      ..style = PaintingStyle.fill;
    final greenBorderPaint = Paint()
      ..color = MonitoringConstants.trendLineColor
      ..strokeWidth = MonitoringConstants.trendDotBorderWidth
      ..style = PaintingStyle.stroke;
    final whiteBorderPaint = Paint()
      ..color = AppColors.surface
      ..strokeWidth = MonitoringConstants.trendDotBorderWidth
      ..style = PaintingStyle.stroke;

    for (final segment in segments) {
      for (final idx in segment) {
        final bucket = buckets[idx];
        final center = Offset(
          _xForIndex(idx),
          _yForRatio(bucket.healthyRatio!, drawableHeight),
        );
        final isSelected = idx == selectedBucketIndex;
        final isRightmost = idx == rightmostDataIndex;
        final radius = isSelected
            ? MonitoringConstants.trendDotSelectedRadius
            : MonitoringConstants.trendDotRadius;

        if (isRightmost) {
          // Titik paling kanan yang berdata: hijau penuh dengan halo putih tipis
          canvas.drawCircle(center, radius, greenFillPaint);
          canvas.drawCircle(center, radius, whiteBorderPaint);
        } else {
          // Titik lain: lingkaran putih berbingkai hijau
          canvas.drawCircle(center, radius, whiteFillPaint);
          canvas.drawCircle(center, radius, greenBorderPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendLinePainter oldDelegate) {
    return oldDelegate.buckets != buckets ||
        oldDelegate.colWidth != colWidth ||
        oldDelegate.selectedBucketIndex != selectedBucketIndex;
  }
}
