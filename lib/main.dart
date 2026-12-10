import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'core/app_services.dart';
import 'core/theme/app_theme.dart';
import 'features/inventory/presentation/fermentation_notice.dart';
import 'features/splash/presentation/splash_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/inventory/presentation/inventory_screen.dart';
import 'features/suppliers/presentation/suppliers_screen.dart';
import 'features/forecast/presentation/forecast_screen.dart';

/// Entry point of the Cacao Cooperative Flutter application.
///
/// Flutter Concept - runApp & StatelessWidget:
/// [runApp] initializes the Flutter engine and inflates the given widget to
/// attach it to the screen. [StatelessWidget] is a widget whose configuration
/// is immutable and does not require mutable internal state.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppServices? services;
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    services = AppServices(
      firestore: FirebaseFirestore.instance,
      auth: FirebaseAuth.instance,
    );
  }
  runApp(CacaoApp(services: services));
}

/// The root widget of the Cacao Cooperative Prototype application.
///
/// Flutter Concept - MaterialApp:
/// MaterialApp wraps a number of widgets that are commonly required for Material
/// design applications (Navigator, Theme, Localizations, etc.).
class CacaoApp extends StatelessWidget {
  const CacaoApp({super.key, this.services});

  final AppServices? services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: MaterialApp(
        title: 'TSAMSI',
        builder: (context, child) => Column(
          children: [
            if (Firebase.apps.isNotEmpty) const FermentationNotice(),
            Expanded(child: child ?? const SizedBox.shrink()),
          ],
        ),
        debugShowCheckedModeBanner: false,

        // Apply our centralized Material 3 theme
        theme: AppTheme.lightTheme,

        // Initial route starts at the animated Splash / Login screen
        initialRoute: '/',

        // Named routes allow predictable navigation across screens
        routes: {
          '/': (context) => const SplashScreen(),
          '/home': (context) => const HomeScreen(),
          '/inventory': (context) => const InventoryScreen(),
          '/suppliers': (context) => const SuppliersScreen(),
          '/forecast': (context) => const ForecastScreen(),
        },
      ),
    );
  }
}
