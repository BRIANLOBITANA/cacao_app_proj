import 'package:material_ui/material_ui.dart';
import 'core/theme/app_theme.dart';
import 'features/splash/presentation/splash_screen.dart';
import 'features/home/presentation/home_screen.dart';
import 'features/inventory/presentation/inventory_screen.dart';
import 'features/process/presentation/process_screen.dart';
import 'features/monitoring/presentation/monitoring_screen.dart';
import 'features/suppliers/presentation/suppliers_screen.dart';
import 'features/forecast/presentation/forecast_screen.dart';

/// Entry point of the Cacao Cooperative Flutter application.
///
/// Flutter Concept - runApp & StatelessWidget:
/// [runApp] initializes the Flutter engine and inflates the given widget to
/// attach it to the screen. [StatelessWidget] is a widget whose configuration
/// is immutable and does not require mutable internal state.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CacaoApp());
}

/// The root widget of the Cacao Cooperative Prototype application.
///
/// Flutter Concept - MaterialApp:
/// MaterialApp wraps a number of widgets that are commonly required for Material
/// design applications (Navigator, Theme, Localizations, etc.).
class CacaoApp extends StatelessWidget {
  const CacaoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Cacao Origin',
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
        '/process': (context) => const ProcessScreen(),
        '/monitoring': (context) => const MonitoringScreen(),
        '/suppliers': (context) => const SuppliersScreen(),
        '/forecast': (context) => const ForecastScreen(),
      },
    );
  }
}
