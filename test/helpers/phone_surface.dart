import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mengatur ukuran layar test agar menyerupai ponsel (390x844 @ 1.0x)
/// dan mengembalikannya ke ukuran semula saat test selesai.
void setPhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Memastikan widget target [finder] terlihat di layar sebelum mengetuknya,
/// lalu menstabilkan animasi dengan batas waktu [settleTimeout].
Future<void> scrollAndTap(
  WidgetTester tester,
  Finder finder, {
  Duration settleTimeout = const Duration(seconds: 5),
}) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    settleTimeout,
  );
  await tester.tap(finder);
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    settleTimeout,
  );
}
