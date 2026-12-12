import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:mytimo/providers/auth_provider.dart';
import 'package:mytimo/providers/dashboard_provider.dart';
import 'package:mytimo/providers/navigation_provider.dart';
import 'package:mytimo/providers/plant_provider.dart';
import 'package:mytimo/screens/main_navigation_screen.dart';
import 'package:mytimo/screens/profile/edit_profile_screen.dart';
import 'package:mytimo/screens/profile/profile_screen.dart';

void main() {
  Widget buildTestableApp({
    required AuthProvider authProvider,
    Size screenSize = const Size(390, 844),
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ChangeNotifierProvider(create: (_) => DashboardProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => PlantProvider()),
      ],
      child: MediaQuery(
        data: MediaQueryData(
          size: screenSize,
          padding: const EdgeInsets.only(top: 24, bottom: 16),
        ),
        child: const MaterialApp(
          home: MainNavigationScreen(),
        ),
      ),
    );
  }

  group('User Profile & Edit Profile Flow Tests', () {
    testWidgets(
      'Tapping Home avatar opens ProfileScreen and navigates to EditProfileScreen',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authProvider = AuthProvider();
        await tester.pumpWidget(buildTestableApp(authProvider: authProvider));
        await tester.pumpAndSettle();

        // Tap avatar icon on Home header
        await tester.tap(find.byKey(const Key('home_avatar_button')));
        await tester.pumpAndSettle();

        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(find.text('Profil Pengguna'), findsOneWidget);
        expect(find.text('Pak Joko Santoso'), findsWidgets);
        expect(find.text('Edit Profil'), findsOneWidget);

        // Navigate to EditProfileScreen
        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();

        expect(find.byType(EditProfileScreen), findsOneWidget);
        expect(find.text('Edit Profil'), findsWidgets);
        expect(find.text('Simpan Perubahan'), findsOneWidget);
      },
    );

    testWidgets(
      'EditProfileScreen validates input and updates AuthProvider profile state',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final authProvider = AuthProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: authProvider,
            child: const MaterialApp(
              home: ProfileScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Edit Profil'));
        await tester.pumpAndSettle();

        // 1. Test invalid empty name & invalid email
        final nameField = find.byType(TextFormField).at(0);
        final emailField = find.byType(TextFormField).at(1);
        final locationField = find.byType(TextFormField).at(2);
        final passwordField = find.byType(TextFormField).at(3);
        final confirmPasswordField = find.byType(TextFormField).at(4);

        await tester.enterText(nameField, '');
        await tester.enterText(emailField, 'salah@yahoo.com');
        await tester.ensureVisible(find.text('Simpan Perubahan'));
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pumpAndSettle();

        expect(find.text('Nama lengkap wajib diisi'), findsOneWidget);
        expect(
          find.text('Email harus menggunakan @gmail.com'),
          findsOneWidget,
        );

        // 2. Test valid update including password & avatar
        await tester.enterText(nameField, 'Mutiara Petani');
        await tester.enterText(emailField, 'mutiara@gmail.com');
        await tester.enterText(locationField, 'Greenhouse Blok B');
        await tester.enterText(passwordField, 'Rahasia@123');
        await tester.enterText(confirmPasswordField, 'Rahasia@123');

        // Open avatar picker and select a preset
        await tester.ensureVisible(find.text('Ubah Foto Profil'));
        await tester.tap(find.text('Ubah Foto Profil'));
        await tester.pumpAndSettle();
        expect(find.text('Pilih Foto Profil'), findsOneWidget);

        await tester.tap(find.text('Kebun Tomat'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Simpan Perubahan'));
        await tester.tap(find.text('Simpan Perubahan'));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        // Back on ProfileScreen with updated details
        expect(find.byType(ProfileScreen), findsOneWidget);
        expect(authProvider.activeProfile.name, 'Mutiara Petani');
        expect(authProvider.activeProfile.email, 'mutiara@gmail.com');
        expect(authProvider.activeProfile.farmLocation, 'Greenhouse Blok B');
        expect(
          authProvider.activeProfile.avatarPath,
          'assets/images/hero_tomatoes.webp',
        );
        expect(find.text('Mutiara Petani'), findsWidgets);
        expect(find.text('mutiara@gmail.com'), findsWidgets);
      },
    );
  });
}
