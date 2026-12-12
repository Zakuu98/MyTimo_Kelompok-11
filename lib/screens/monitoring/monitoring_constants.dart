import 'package:flutter/material.dart';

/// Konstanta visual spesifik Figma untuk Modul 4 (Monitoring Tanaman)
/// yang belum ada di lib/theme global (AppColors, AppSizes, AppTextStyles).
class MonitoringConstants {
  MonitoringConstants._();

  // --- WARNA SPESIFIK FIGMA (Modul 4) ---
  /// Warna latar belakang layar Frame 27 (#F3EDED)
  static const Color screenBackground = Color(0xFFF3F5F0);

  /// Warna hijau tombol utama "+ Tambah Tanaman Baru" / "Pindai Tanaman" (#2D7A42)
  static const Color primaryActionGreen = Color(0xFF2D7A42);

  /// Warna teks judul empty state (#111827)
  static const Color emptyTitleColor = Color(0xFF111827);

  /// Indikator notifikasi belum dibaca pada lonceng (#FF3B30)
  static const Color unreadBadgeRed = Color(0xFFFF3B30);

  /// Latar belakang tombol lonceng (putih transparan 25%)
  static const Color bellBackground = Color.fromRGBO(255, 255, 255, 0.25);

  /// Border tombol lonceng (putih transparan 60%)
  static const Color bellBorder = Color.fromRGBO(255, 255, 255, 0.60);

  // Gradient Header Vertikal (#599151 -> #2C961B -> #6FBD5F)
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.55, 1.0],
    colors: [
      Color(0xFF599151), // 0%
      Color(0xFF2C961B), // 55%
      Color(0xFF6FBD5F), // 100%
    ],
  );

  // Gradient Tombol Pindai di Bottom Nav (#D9221E -> #D46031 -> #E89A42)
  static const LinearGradient scanButtonGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFD9221E), // 0%
      Color(0xFFD46031), // 50%
      Color(0xFFE89A42), // 100%
    ],
  );

  // Gradient Icon Box Logo Scan di Tengah (#DF4B2C -> #E89746 horizontal)
  static const LinearGradient scanBoxGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFDF4B2C), // 0%
      Color(0xFFE89746), // 100%
    ],
  );

  /// Warna item navigasi aktif untuk tab 'Monitor' (#178401)
  static const Color navActiveMonitor = Color(0xFF178401);

  /// Warna item navigasi non-aktif (#8E8E8E)
  static const Color navInactive = Color(0xFF8E8E8E);

  /// Warna label tombol pindai (#D91C1C)
  static const Color navScanLabel = Color(0xFFD91C1C);

  // --- KARTU TANAMAN YANG DIPANTAU (27_Belum_Ada_Pemeriksaan) ---
  /// Latar belakang badge 'Aktif Pantau' (#C5F3C1)
  static const Color activeBadgeBg = Color(0xFFC5F3C1);

  /// Teks badge 'Aktif Pantau' (#178401)
  static const Color activeBadgeText = Color(0xFF178401);

  /// Label 'TANAMAN YANG DIPANTAU' (#8E8E8E)
  static const Color plantLabelColor = Color(0xFF8E8E8E);

  /// Border kontainer empty state (#E5E7EB)
  static const Color emptyCardBorder = Color(0xFFE5E7EB);

  // Warna Ilustrasi Pot Tanaman (Frame 27_Belum_Ada_Tanaman)
  static const Color potBody = Color(0xFFD97706);
  static const Color potShadow = Color(0xFFB45309);
  static const Color potRim = Color(0xFFF59E0B);
  static const Color potSoil = Color(0xFF3E2723);
  static const Color sproutLightGreen = Color(0xFF82C43C);
  static const Color potGroundShadow = Color(0xFFE2E8F0);

  // --- UKURAN SPESIFIK FIGMA ---
  static const double headerRadius = 28.0;
  static const double bellSize = 46.0;
  static const double bellIconSize = 22.0;
  static const double unreadBadgeSize = 9.0;
  static const double unreadBadgeBorder = 1.5;

  static const double plantCardWidth = 342.0;
  static const double plantCardHeight = 84.0;
  static const double plantCardRadius = 24.0;
  static const double plantImageSize = 60.0;
  static const double plantImageRadius = 16.0;

  static const double emptyCardWidth = 342.0;
  static const double emptyCardRadius = 24.0;
  static const double scanLogoBoxSize = 68.0;
  static const double scanLogoBoxRadius = 20.0;
  static const double scanLogoIconSize = 36.0;

  static const double emptyContainerMaxWidth = 324.0;
  static const double actionButtonWidth = 214.0;
  static const double actionButtonHeight = 46.0;
  static const double actionButtonFontSize = 13.5;

  // Alias untuk kompatibilitas tombol di Frame 27_Belum_Ada_Tanaman
  static const double addPlantButtonWidth = 214.0;
  static const double addPlantButtonHeight = 46.0;
  static const double addPlantButtonFontSize = 13.5;

  static const double bottomNavHeight = 80.0;
  static const double bottomNavTotalHeight = 98.0;
  static const double bottomNavProtrusionHeight = bottomNavTotalHeight - bottomNavHeight;
  static const double bottomNavRadius = 24.0;
  static const double scanRingOuterSize = 72.0;
  static const double scanRingInnerSize = 60.0;
  static const double scanIconSize = 28.0;

  // --- SHADOWS FIGMA ---
  static const List<BoxShadow> headerShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.14),
      offset: Offset(0, 4),
      blurRadius: 10,
    ),
  ];

  static const List<BoxShadow> plantCardShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.09),
      offset: Offset(0, 4),
      blurRadius: 14,
    ),
  ];

  static const List<BoxShadow> scanLogoShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.30),
      offset: Offset(0, 6),
      blurRadius: 14,
    ),
  ];

  static const List<BoxShadow> bottomNavShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.10),
      offset: Offset(0, -4),
      blurRadius: 16,
    ),
  ];

  static const List<BoxShadow> scanButtonShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.18),
      offset: Offset(0, 4),
      blurRadius: 12,
    ),
  ];

  // --- KONDISI 3 (27_Baru_1_Pemeriksaan) ---
  /// Gradient kartu status perkembangan horizontal (#599151 0%, #2C961B 60%, #106804 100%)
  static const LinearGradient statusCardGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    stops: [0.0, 0.60, 1.0],
    colors: [
      Color(0xFF599151), // 0%
      Color(0xFF2C961B), // 60%
      Color(0xFF106804), // 100%
    ],
  );

  /// Shadow kartu status perkembangan
  static const List<BoxShadow> statusCardShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.20),
      offset: Offset(0, 6),
      blurRadius: 16,
    ),
  ];

  static const double statusCardRadius = 26.0;

  /// Gradient latar belakang ikon fitur aktif (#C5F3C1 -> #E7FDDD vertikal)
  static const LinearGradient featureIconBgGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0xFFC5F3C1),
      Color(0xFFE7FDDD),
    ],
  );

  /// Gradient latar belakang ikon fitur terkunci (opacity 0.7)
  static const LinearGradient featureIconBgGradientLocked = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color.fromRGBO(197, 243, 193, 0.70),
      Color.fromRGBO(231, 253, 221, 0.70),
    ],
  );

  /// Radius kartu fitur
  static const double featureCardRadius = 22.0;

  /// Shadow kartu fitur & kartu pemeriksaan terbaru
  static const List<BoxShadow> featureCardShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.09),
      offset: Offset(0, 4),
      blurRadius: 14,
    ),
  ];

  static const double latestExamCardRadius = 20.0;
  static const double latestExamPhotoSize = 52.0;
  static const double latestExamPhotoRadius = 14.0;

  // --- KONDISI 4 (27_Monitoring_Tanaman - Multiple Diagnosis) ---
  /// Gradient kartu status perkembangan: Membaik (Sesuai CSS Figma Frame 27)
  static const LinearGradient statusCardGradientImproved = statusCardGradient;

  /// Gradient kartu status perkembangan: Memburuk (Oranye-Merah)
  static const LinearGradient statusCardGradientWorsened = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    stops: [0.0, 0.60, 1.0],
    colors: [
      Color(0xFFDC2626), // 0%
      Color(0xFFB91C1C), // 60%
      Color(0xFF7F1D1D), // 100%
    ],
  );

  /// Gradient kartu status perkembangan: Tetap (Slate-Green / Abu-Hijau)
  static const LinearGradient statusCardGradientSame = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    stops: [0.0, 0.60, 1.0],
    colors: [
      Color(0xFF4B6B50), // 0%
      Color(0xFF355239), // 60%
      Color(0xFF223825), // 100%
    ],
  );

  /// Warna badge tren pada kartu pemeriksaan terbaru
  static const Color trendImprovedBg = Color(0xFFC5F3C1);
  static const Color trendImprovedText = Color(0xFF178401);

  static const Color trendWorsenedBg = Color(0xFFFFD8D8);
  static const Color trendWorsenedText = Color(0xFFD91C1C);

  static const Color trendSameBg = Color(0xFFE5E7EB);
  static const Color trendSameText = Color(0xFF4B5563);

  // --- HALAMAN 28 (28_Timeline_Kondisi) ---
  /// Warna awal garis timeline (hijau tua aplikasi #2D7A42)
  static const Color timelineLineStart = Color(0xFF2D7A42);

  /// Warna tengah garis timeline (hijau muda #C8E6C9)
  static const Color timelineLineMid = Color(0xFFC8E6C9);

  /// Warna ujung akhir garis timeline (memudar hampir transparan)
  static const Color timelineLineEnd = Color(0x0DC8E6C9);

  /// Gradient garis timeline vertikal utuh untuk seluruh daftar kronologi
  static const LinearGradient timelineLineGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: [0.0, 0.70, 1.0],
    colors: [
      timelineLineStart,
      timelineLineMid,
      timelineLineEnd,
    ],
  );

  /// Warna node timeline
  static const Color timelineNodeImproved = Color(0xFF389D33);
  static const Color timelineNodeWorsened = Color(0xFFD91C1C);
  static const Color timelineNodeSame = Color(0xFFBA6900);
  static const Color timelineNodeFirst = Color(0xFF8E8E8E);

  /// Gradient chip filter aktif (linear-gradient(90deg, #389D33 0%, #178401 100%))
  static const LinearGradient filterChipActiveGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFF389D33),
      Color(0xFF178401),
    ],
  );

  /// Radius kartu timeline
  static const double timelineCardRadius = 20.0;

  /// Warna merah tombol "Batal" mode pilih (konsisten dengan trendWorsenedText pada chip Memburuk)
  static const Color cancelButtonRed = trendWorsenedText;

  /// Warna tombol aksi bandingkan saat nonaktif (#8E8E8E, abu-abu pekat)
  static const Color compareButtonDisabledBg = navInactive;

  /// Gradient horizontal tombol aktif "Bandingkan 2 Pemeriksaan"
  static const LinearGradient compareButtonGradient = filterChipActiveGradient;

  /// Shadow halus tombol aktif "Bandingkan 2 Pemeriksaan" (sesuai CSS Figma)
  static const List<BoxShadow> compareButtonShadow = [
    BoxShadow(
      color: Color.fromRGBO(0, 38, 0, 0.22),
      offset: Offset(0, 6),
      blurRadius: 14,
    ),
  ];

  /// Ukuran dan padding area tombol bawah pada mode pilih bandingkan
  static const double compareButtonHeight = 52.0; // sama dengan AppSizes.buttonHeight
  static const double compareButtonRadius = 20.0; // sama dengan AppSizes.radiusXL
  static const double compareButtonFontSize = 15.0;
  static const double selectionBarTopPadding = 8.0; // sama dengan AppSizes.p8
  static const double selectionBarBottomPadding = bottomNavProtrusionHeight;
  static const double selectionBarHeight =
      selectionBarTopPadding + compareButtonHeight + selectionBarBottomPadding;

  // --- HALAMAN 29 (29_Perbandingan) ---
  /// Tinggi dan radius kartu pemilih & analisis perbandingan
  static const double comparisonSelectorHeight = 70.0;
  static const double comparisonSelectorDividerHeight = 42.0;
  static const double comparisonCardRadius = 22.0;
  static const double comparisonActionRadius = 16.0;

  /// Ukuran kartu foto berdampingan pada halaman Perbandingan
  static const double comparisonPhotoHeight = 172.0;
  static const Color comparisonPhotoPlaceholderBg = Color(0xFF0B3D0B);
  static const Color comparisonPhotoPlaceholderIcon = Color(0x557AB757);
  static const double comparisonDateChipRadius = 12.0;
  static const double comparisonCaptionRadius = 13.0;
  static const Color comparisonCaptionHealthyBg = navActiveMonitor;
  static const Color comparisonCaptionInfectedBg = navScanLabel;

  // --- HALAMAN 30 (30_Statistik_Diagnosis) ---
  /// Dimensi kartu rentang tanggal dan kartu ringkasan statistik
  static const double statisticsDateCardHeight = 50.0;
  static const double statisticsDateCardRadius = 25.0;
  static const double statisticsSummaryCardMinHeight = 80.0;
  static const double statisticsSummaryCardRadius = 20.0;

  /// Ukuran bar horizontal distribusi dan grafik garis tren sehat
  static const double statisticsBarTrackHeight = 8.0;
  static const double statisticsBarTrackRadius = 4.0;
  static const double trendChartPlotHeight = 132.0;
  static const double trendChartXAxisHeight = 36.0;
  static const double trendChartMinColumnWidth = 44.0;
  static const double trendChartYAxisWidth = 34.0;
  static const double trendLineStrokeWidth = 2.5;
  static const double trendGridStrokeWidth = 1.0;
  static const double trendDotRadius = 4.5;
  static const double trendDotSelectedRadius = 6.5;
  static const double trendDotBorderWidth = 2.2;
  static const Color trendLineColor = timelineNodeImproved; // #389D33
  static const Color trendGridLineColor = emptyCardBorder; // #E5E7EB
  static const LinearGradient trendAreaFillGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color.fromRGBO(56, 157, 51, 0.35),
      Color.fromRGBO(56, 157, 51, 0.0),
    ],
  );

  /// Gradient batang horizontal penyakit terinfeksi (#D91C1C -> #E89746)
  static const LinearGradient statisticsInfectedBarGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFD91C1C),
      Color(0xFFE89746),
    ],
  );

  /// Warna latar keterangan bawah grafik ("Dihitung dari diagnosis yang tersimpan.")
  static const Color statisticsNoteBg = Color(0xFFE7F8E4);
  static const double statisticsNoteRadius = 12.0;

  // --- HALAMAN 30a (Bottom Sheet Pemilih Rentang Tanggal) ---
  static const double datePickerMaxHeightFactor = 0.85;
  static const double datePickerSheetRadius = 28.0;
  static const double datePickerHandleWidth = 40.0;
  static const double datePickerHandleHeight = 4.0;
  static const Color datePickerHandleColor = Color(0xFFD1D5DB);
  static const double datePickerChipHeight = 32.0;
  static const double datePickerChipRadius = 16.0;
  static const double datePickerUnderlineActive = 2.5;
  static const double datePickerUnderlineInactive = 1.0;

  static const Color calendarRangeFillBg = statisticsNoteBg;
  static const Color calendarEndpointGreen = navActiveMonitor;
  static const Color calendarDisabledText = Color(0xFFD1D5DB);
  static const double calendarDayCellHeight = 42.0;
  static const double calendarDayCircleSize = 34.0;
  static const double calendarDataDotSize = 4.0;
  static const double calendarLegendDotSize = 6.0;

  // --- HALAMAN 31 (31_Rekap_Perkembangan & Dialog Hapus) ---
  static const double recapBannerRadius = statusCardRadius; // 26.0
  static const double recapAddButtonHeight = 32.0;
  static const double recapAddButtonRadius = 16.0;
  static const Color recapRowDividerColor = Color(0xFFEEF0EE);
  static const double recapActionTapSize = 40.0;

  /// Tombol "Cetak Laporan Perkembangan (PDF)"
  static const Color recapPrintButtonBg = Color(0xFFD3F0CF);
  static const Color recapPrintButtonText = Color(0xFF106804);
  static const double recapPrintButtonHeight = 48.0;
  static const double recapPrintButtonRadius = 20.0;

  /// Menu popup aksi record
  static const double recapMenuRadius = 22.0;

  /// Dialog Hapus Record Monitoring
  static const double deleteDialogRadius = 30.0;
  static const double deleteDialogFabOuterSize = 61.0;
  static const double deleteDialogFabInnerSize = 49.0;
  static const Color deleteDialogDateText = recapPrintButtonText; // #106804
  static const double deleteDialogButtonHeight = 44.0;
  static const double deleteDialogButtonRadius = 20.0;

  /// Gradient tombol konfirmasi hapus (#D91C1C -> #E89746)
  static const LinearGradient deleteConfirmGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [
      Color(0xFFD91C1C),
      Color(0xFFE89746),
    ],
  );

  // --- HALAMAN 31e (31e_Detail_Record) ---
  static const double recordDetailPhotoHeight = 180.0;
  static const double recordDetailPhotoRadius = 26.0;
  static const double recordDetailActionHeight = 46.0;
  static const double recordDetailActionRadius = 20.0;
  static const double recordDetailNoteLineHeight = 17.0 / 12.0;
  static const double recordDetailNoteLetterSpacing = 0.36; // 0.03em x 12px

  // --- HALAMAN 31a / 31b (Form Tambah & Edit Monitoring Record) ---
  static const Color recordFormLockedBg = Color(0xFFF3F4F6);
  static const double recordFormFieldHeight = 48.0;
  static const double recordFormFieldRadius = 14.0;
  static const double recordFormDropdownMaxHeight = 240.0;
  static const double recordFormButtonHeight = 48.0;
  static const double recordFormButtonRadius = 20.0;
}
