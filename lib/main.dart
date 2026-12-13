import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'models/plant_model.dart';
import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/navigation_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/plant_provider.dart';
import 'providers/scan_history_provider.dart';
import 'providers/treatment_provider.dart';
import 'services/notification_service.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/landing/landing_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/monitoring/monitoring_dashboard_screen.dart';
import 'screens/monitoring/repositories/monitoring_record_repository_interface.dart';
import 'screens/plant_list/add_plant_screen.dart';
import 'screens/plant_list/edit_plant_screen.dart';
import 'screens/plant_list/plant_detail_screen.dart';
import 'screens/plant_list/plant_list_screen.dart';
import 'screens/profile/edit_profile_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/scan/camera_scan_screen.dart';
import 'screens/scan/scan_history_screen.dart';
import 'screens/treatment/treatment_plan_screen.dart';
import 'screens/treatment/treatment_recommendation_screen.dart';
import 'screens/treatment/treatment_status_screen.dart';
import 'theme/app_colors.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  NotificationService.instance.initialize();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  final authProvider = AuthProvider();
  await authProvider.initialized;
  final String resolvedInitialRoute;
  if (authProvider.isAuthenticated) {
    resolvedInitialRoute = '/home';
  } else if (authProvider.hasUserCreatedAccount) {
    resolvedInitialRoute = '/login';
  } else {
    resolvedInitialRoute = '/';
  }
  runApp(MyApp(
    authProvider: authProvider,
    initialRoute: resolvedInitialRoute,
  ));
}

class MyApp extends StatelessWidget {
  final AuthProvider? authProvider;
  final String initialRoute;

  const MyApp({
    super.key,
    this.authProvider,
    this.initialRoute = '/',
  });

  @override
  Widget build(BuildContext context) {
    return MyTimoApp(
      authProvider: authProvider,
      initialRoute: initialRoute,
    );
  }
}

class MyTimoApp extends StatelessWidget {
  final AuthProvider? authProvider;
  final String initialRoute;

  const MyTimoApp({
    super.key,
    this.authProvider,
    this.initialRoute = '/',
  });

  @override
  Widget build(BuildContext context) {
    NotificationService.instance.processPendingLaunchPayloadIfReady();
    return MultiProvider(
      providers: [
        if (authProvider != null)
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider!)
        else
          ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProxyProvider<AuthProvider, NotificationProvider>(
          create: (_) => NotificationProvider(),
          update: (_, auth, notifs) {
            final n = notifs ?? NotificationProvider();
            n.syncUser(auth.activeStorageUserId);
            return n;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, DashboardProvider>(
          create: (_) => DashboardProvider(),
          update: (_, auth, dash) {
            final d = dash ?? DashboardProvider();
            d.syncUser(auth.activeStorageUserId);
            return d;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, PlantProvider>(
          create: (_) => PlantProvider(),
          update: (_, auth, plants) {
            final p = plants ?? PlantProvider();
            final uid = auth.activeStorageUserId;
            InMemoryMonitoringRecordRepository.shared.setUserId(uid);
            p.syncUser(uid);
            return p;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, ScanHistoryProvider>(
          create: (_) => ScanHistoryProvider(),
          update: (_, auth, scans) {
            final s = scans ?? ScanHistoryProvider();
            s.syncUser(auth.activeStorageUserId);
            return s;
          },
        ),
        ChangeNotifierProxyProvider<AuthProvider, TreatmentProvider>(
          create: (_) => TreatmentProvider(),
          update: (_, auth, treatments) {
            final t = treatments ?? TreatmentProvider();
            t.syncUser(auth.activeStorageUserId);
            return t;
          },
        ),
      ],
      child: MaterialApp(
        navigatorKey: NotificationService.instance.navigatorKey,
        title: 'MyTimo',
        debugShowCheckedModeBanner: false,
        builder: (context, child) {
          final dismissedChild = GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: child ?? const SizedBox.shrink(),
          );
          if (!kIsWeb || child == null) return dismissedChild;
          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth <= 500) {
                return dismissedChild;
              }
              return ColoredBox(
                color: const Color(0xFF0d0d1a),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: FittedBox(
                      fit: BoxFit.contain,
                      child: Container(
                        width: 390,
                        height: 844,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(44),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0xAA000000),
                              blurRadius: 70,
                              spreadRadius: 20,
                            ),
                          ],
                        ),
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            size: const Size(390, 844),
                            padding: EdgeInsets.zero,
                            viewPadding: EdgeInsets.zero,
                            viewInsets: EdgeInsets.zero,
                          ),
                          child: dismissedChild,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryGreen,
          primary: AppColors.primaryGreen,
          secondary: AppColors.tomatoRed,
          surface: AppColors.surface,
        ),
        scaffoldBackgroundColor: AppColors.background,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
          titleTextStyle: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      initialRoute: initialRoute,
      routes: {
        '/': (context) => const LandingScreen(),
        '/login': (context) => const LoginScreen(),
        '/register': (context) => const RegisterScreen(),
        '/forgot-password': (context) => const ForgotPasswordScreen(),
        '/home': (context) => const MainNavigationScreen(),
        '/plants': (context) => const PlantListScreen(),
        '/add-plant': (context) => const AddPlantScreen(),
        '/scan': (context) => const CameraScanScreen(),
        '/history': (context) => const ScanHistoryScreen(),
        '/treatment': (context) => const TreatmentPlanScreen(),
        '/treatment/recommendation': (context) =>
            const TreatmentRecommendationScreen(),
        '/treatment/status': (context) => const TreatmentStatusScreen(),
        '/monitoring': (context) => const MonitoringDashboardScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/edit-profile': (context) => const EditProfileScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/plant-detail') {
          final plant = settings.arguments as PlantModel?;
          if (plant != null) {
            return MaterialPageRoute(
              builder: (context) => PlantDetailScreen(plant: plant),
            );
          }
        }
        if (settings.name == '/edit-plant') {
          final plant = settings.arguments as PlantModel?;
          if (plant != null) {
            return MaterialPageRoute(
              builder: (context) => EditPlantScreen(plant: plant),
            );
          }
        }
        return null;
      },
      ),
    );
  }
}
