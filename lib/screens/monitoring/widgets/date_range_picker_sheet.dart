import 'package:flutter/material.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_sizes.dart';
import '../models/statistics_models.dart';
import '../monitoring_constants.dart';
import 'monitoring_date_helper.dart';
import 'monitoring_gradient_button.dart';

/// Bottom sheet pemilih rentang tanggal khusus Modul 4 (pengganti `showDateRangePicker` sistem).
///
/// Menyediakan chip preset cepat (`7 Hari`, `30 Hari`, `90 Hari`, `Bulan Ini`, `Semua`),
/// dua kolom indikator `"Mulai"` & `"Sampai"`, kalender satu bulan berbahasa Indonesia (Sen-Min)
/// dengan penanda titik hijau untuk tanggal yang memiliki data diagnosis,
/// serta tombol `"Batal"` dan `"Terapkan"`.
class DateRangePickerSheet extends StatefulWidget {
  final DateRange initialRange;
  final DateTime now;
  final DateTime? earliestDiagnosisDate;
  final Set<DateTime> daysWithData;
  final ValueChanged<DateRange>? onApply;

  const DateRangePickerSheet({
    super.key,
    required this.initialRange,
    required this.now,
    this.earliestDiagnosisDate,
    this.daysWithData = const {},
    this.onApply,
  });

  @override
  State<DateRangePickerSheet> createState() => _DateRangePickerSheetState();
}

class _DateRangePickerSheetState extends State<DateRangePickerSheet> {
  late RangeSelection _selection;
  RangePreset? _activePreset;
  late int _displayedYear;
  late int _displayedMonth;
  late DateTime _today;
  late DateTime _firstDate;

  @override
  void initState() {
    super.initState();
    _today = DateTime(widget.now.year, widget.now.month, widget.now.day);
    _firstDate = resolveStatisticsFirstDate(
      widget.now,
      widget.earliestDiagnosisDate,
    );

    final initStart = widget.initialRange.startOfDay;
    final initEnd = DateTime(
      widget.initialRange.end.year,
      widget.initialRange.end.month,
      widget.initialRange.end.day,
    );
    _selection = RangeSelection(start: initStart, end: initEnd);
    _activePreset = detectPreset(
      widget.initialRange,
      widget.now,
      widget.earliestDiagnosisDate,
    );

    // Tampilkan bulan akhir rentang awal (bulan berjalan untuk preset default)
    _displayedYear = initEnd.year;
    _displayedMonth = initEnd.month;
  }

  bool get _canGoPrevMonth {
    return _displayedYear > _firstDate.year ||
        (_displayedYear == _firstDate.year && _displayedMonth > _firstDate.month);
  }

  bool get _canGoNextMonth {
    return _displayedYear < _today.year ||
        (_displayedYear == _today.year && _displayedMonth < _today.month);
  }

  void _goPrevMonth() {
    if (!_canGoPrevMonth) return;
    setState(() {
      if (_displayedMonth == 1) {
        _displayedYear -= 1;
        _displayedMonth = 12;
      } else {
        _displayedMonth -= 1;
      }
    });
  }

  void _goNextMonth() {
    if (!_canGoNextMonth) return;
    setState(() {
      if (_displayedMonth == 12) {
        _displayedYear += 1;
        _displayedMonth = 1;
      } else {
        _displayedMonth += 1;
      }
    });
  }

  void _handlePresetTap(RangePreset preset) {
    final presetRange = rangeForPreset(
      preset,
      widget.now,
      widget.earliestDiagnosisDate,
    );
    final startDay = presetRange.startOfDay;
    final endDay = DateTime(
      presetRange.end.year,
      presetRange.end.month,
      presetRange.end.day,
    );

    setState(() {
      _activePreset = preset;
      _selection = RangeSelection(start: startDay, end: endDay);
      // Lompat kalender ke bulan tanggal awal rentang
      _displayedYear = startDay.year;
      _displayedMonth = startDay.month;
    });
  }

  void _handleDayTap(DateTime day) {
    if (day.isAfter(_today) || day.isBefore(_firstDate)) return;

    setState(() {
      _selection = applyDayTap(_selection, day);
      // Memilih tanggal manual menonaktifkan semua chip preset
      _activePreset = null;
    });
  }

  void _handleApply() {
    if (_selection.start == null || _selection.end == null) return;
    final applied = DateRange(
      start: _selection.start!,
      end: _selection.end!,
    );
    widget.onApply?.call(applied);
    Navigator.of(context).pop(applied);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight =
        MediaQuery.of(context).size.height * MonitoringConstants.datePickerMaxHeightFactor;
    final canApply = _selection.start != null && _selection.end != null;
    final isEditingStart = _selection.start == null || _selection.end != null;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Material(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(MonitoringConstants.datePickerSheetRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.p24,
            AppSizes.p12,
            AppSizes.p24,
            AppSizes.p24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Handle & Judul
              Center(
                child: Container(
                  width: MonitoringConstants.datePickerHandleWidth,
                  height: MonitoringConstants.datePickerHandleHeight,
                  decoration: BoxDecoration(
                    color: MonitoringConstants.datePickerHandleColor,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
              ),
              const SizedBox(height: AppSizes.p16),
              const Text(
                'Pilih Rentang Tanggal',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 17.0,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
              ),

              const SizedBox(height: AppSizes.p14),

              // 2. Chip Pilihan Cepat
              Wrap(
                spacing: AppSizes.p8,
                runSpacing: AppSizes.p8,
                children: RangePreset.values.map((preset) {
                  final isActive = _activePreset == preset;
                  return _buildPresetChip(preset, isActive);
                }).toList(),
              ),

              const SizedBox(height: AppSizes.p16),

              // 3. Kolom "Mulai" & "Sampai" dengan panah di tengah
              _buildStartEndDisplay(isEditingStart),

              const SizedBox(height: AppSizes.p16),

              // 4. Kalender Satu Bulan (Sen-Min)
              _buildCalendarSection(),

              const SizedBox(height: AppSizes.p10),

              // Keterangan titik hijau
              Row(
                children: [
                  Container(
                    width: MonitoringConstants.calendarLegendDotSize,
                    height: MonitoringConstants.calendarLegendDotSize,
                    decoration: const BoxDecoration(
                      color: MonitoringConstants.calendarEndpointGreen,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSizes.p6),
                  const Text(
                    'Ada data diagnosis',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.0,
                      fontWeight: FontWeight.w500,
                      color: MonitoringConstants.plantLabelColor,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSizes.p20),

              // 5. Tombol Bawah: "Batal" (merah pil) & "Terapkan" (gradien hijau)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, AppSizes.buttonHeight),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSizes.roundedFull,
                        ),
                        side: const BorderSide(
                          color: MonitoringConstants.cancelButtonRed,
                          width: 1.2,
                        ),
                        backgroundColor: AppColors.surface,
                        foregroundColor: MonitoringConstants.cancelButtonRed,
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.p12),
                  Expanded(
                    child: MonitoringGradientButton(
                      label: 'Terapkan',
                      onPressed: canApply ? _handleApply : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildPresetChip(RangePreset preset, bool isActive) {
    final radius = BorderRadius.circular(MonitoringConstants.datePickerChipRadius);
    return Container(
      key: ValueKey('preset_chip_${preset.name}'),
      height: MonitoringConstants.datePickerChipHeight,
      decoration: BoxDecoration(
        gradient: isActive ? MonitoringConstants.filterChipActiveGradient : null,
        color: isActive ? null : AppColors.surface,
        borderRadius: radius,
        border: isActive
            ? null
            : Border.all(color: MonitoringConstants.emptyCardBorder, width: 1.0),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: () => _handlePresetTap(preset),
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  preset.label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: isActive ? AppColors.textWhite : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStartEndDisplay(bool isEditingStart) {
    final startText = _selection.start != null
        ? MonitoringDateHelper.formatShortDate(_selection.start!)
        : 'Pilih tanggal';
    final endText = _selection.end != null
        ? MonitoringDateHelper.formatShortDate(_selection.end!)
        : 'Pilih tanggal';

    return Row(
      children: [
        Expanded(
          child: _buildDateFieldColumn(
            label: 'Mulai',
            valueText: startText,
            hasValue: _selection.start != null,
            isActiveField: isEditingStart,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSizes.p12),
          child: Icon(
            Icons.arrow_forward_rounded,
            size: 18.0,
            color: MonitoringConstants.plantLabelColor,
          ),
        ),
        Expanded(
          child: _buildDateFieldColumn(
            label: 'Sampai',
            valueText: endText,
            hasValue: _selection.end != null,
            isActiveField: !isEditingStart,
          ),
        ),
      ],
    );
  }

  Widget _buildDateFieldColumn({
    required String label,
    required String valueText,
    required bool hasValue,
    required bool isActiveField,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 11.0,
            fontWeight: FontWeight.w500,
            color: MonitoringConstants.plantLabelColor,
          ),
        ),
        const SizedBox(height: AppSizes.p4),
        Text(
          valueText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13.0,
            fontWeight: hasValue ? FontWeight.w700 : FontWeight.w500,
            color: hasValue ? Colors.black : MonitoringConstants.plantLabelColor,
          ),
        ),
        const SizedBox(height: AppSizes.p6),
        Container(
          height: isActiveField
              ? MonitoringConstants.datePickerUnderlineActive
              : MonitoringConstants.datePickerUnderlineInactive,
          decoration: BoxDecoration(
            color: isActiveField
                ? MonitoringConstants.calendarEndpointGreen
                : MonitoringConstants.emptyCardBorder,
            borderRadius: BorderRadius.circular(2.0),
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarSection() {
    final cells = buildMonthGrid(_displayedYear, _displayedMonth);
    final rowCount = cells.length ~/ 7;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Baris navigasi bulan ("November 2026")
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: _canGoPrevMonth ? _goPrevMonth : null,
              icon: Icon(
                Icons.chevron_left_rounded,
                color: _canGoPrevMonth
                    ? Colors.black
                    : MonitoringConstants.calendarDisabledText,
              ),
              tooltip: 'Bulan sebelumnya',
            ),
            Text(
              MonitoringDateHelper.formatMonthYear(_displayedYear, _displayedMonth),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14.0,
                fontWeight: FontWeight.w700,
                color: Colors.black,
              ),
            ),
            IconButton(
              onPressed: _canGoNextMonth ? _goNextMonth : null,
              icon: Icon(
                Icons.chevron_right_rounded,
                color: _canGoNextMonth
                    ? Colors.black
                    : MonitoringConstants.calendarDisabledText,
              ),
              tooltip: 'Bulan berikutnya',
            ),
          ],
        ),

        const SizedBox(height: AppSizes.p4),

        // Baris nama hari Sen-Min
        Row(
          children: MonitoringDateHelper.shortWeekdays.map((dayName) {
            return Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.p4),
                  child: Text(
                    dayName,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: MonitoringConstants.plantLabelColor,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),

        const SizedBox(height: AppSizes.p4),

        // Grid tanggal per baris minggu
        for (int row = 0; row < rowCount; row++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2.0),
            child: Row(
              children: [
                for (int col = 0; col < 7; col++)
                  Expanded(
                    child: _buildDayCell(cells[row * 7 + col]),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildDayCell(DateTime? cellDate) {
    if (cellDate == null) {
      return const SizedBox(height: MonitoringConstants.calendarDayCellHeight);
    }

    final isDisabled = cellDate.isAfter(_today) || cellDate.isBefore(_firstDate);
    final startDay = _selection.start;
    final endDay = _selection.end;

    final isStart = startDay != null && cellDate == startDay;
    final isEnd = endDay != null && cellDate == endDay;
    final isEndpoint = isStart || isEnd;
    final isSingleDay = isStart && isEnd;
    final inRange = startDay != null &&
        endDay != null &&
        !cellDate.isBefore(startDay) &&
        !cellDate.isAfter(endDay);

    final hasData = widget.daysWithData.contains(cellDate);

    final Color textColor;
    if (isEndpoint) {
      textColor = AppColors.textWhite;
    } else if (isDisabled) {
      textColor = MonitoringConstants.calendarDisabledText;
    } else {
      textColor = Colors.black;
    }

    return Semantics(
      label: MonitoringDateHelper.formatFullDate(cellDate),
      button: true,
      enabled: !isDisabled,
      selected: isEndpoint,
      excludeSemantics: true,
      child: InkWell(
        onTap: isDisabled ? null : () => _handleDayTap(cellDate),
        borderRadius: BorderRadius.circular(MonitoringConstants.calendarDayCircleSize),
        child: SizedBox(
          height: MonitoringConstants.calendarDayCellHeight,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Strip hijau muda memanjang untuk rentang terpilih (termasuk lintas bulan)
              if (inRange && !isSingleDay)
                Positioned.fill(
                  top: 4.0,
                  bottom: 4.0,
                  child: Align(
                    alignment: isStart
                        ? Alignment.centerRight
                        : (isEnd ? Alignment.centerLeft : Alignment.center),
                    child: FractionallySizedBox(
                      widthFactor: (isStart || isEnd) ? 0.5 : 1.0,
                      heightFactor: 1.0,
                      child: Container(
                        color: MonitoringConstants.calendarRangeFillBg,
                      ),
                    ),
                  ),
                ),

              // Lingkaran hijau penuh untuk ujung awal/akhir rentang
              if (isEndpoint)
                Container(
                  width: MonitoringConstants.calendarDayCircleSize,
                  height: MonitoringConstants.calendarDayCircleSize,
                  decoration: const BoxDecoration(
                    color: MonitoringConstants.calendarEndpointGreen,
                    shape: BoxShape.circle,
                  ),
                ),

              // Angka tanggal & titik penanda data diagnosis
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${cellDate.day}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13.0,
                      fontWeight: isEndpoint ? FontWeight.w700 : FontWeight.w500,
                      color: textColor,
                    ),
                  ),
                  if (hasData) ...[
                    const SizedBox(height: 1.0),
                    Container(
                      width: MonitoringConstants.calendarDataDotSize,
                      height: MonitoringConstants.calendarDataDotSize,
                      decoration: BoxDecoration(
                        color: isEndpoint
                            ? AppColors.textWhite
                            : (isDisabled
                                ? MonitoringConstants.calendarDisabledText
                                : MonitoringConstants.calendarEndpointGreen),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
