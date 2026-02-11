import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'screens/home_dashboard.dart';
import 'screens/ar_measure_screen.dart';
import 'screens/ar_camera_screen.dart';
import 'screens/measurement_results_screen.dart';
import 'screens/fence_calculator_screen.dart';
import 'screens/title_deed_matcher_screen.dart';
import 'screens/dispute_visualizer_screen.dart';
import 'screens/land_insights_screen.dart';
import 'screens/saved_plots_screen.dart';
import 'screens/settings_screen.dart';
import 'services/database_service.dart';
import 'services/disclaimer_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize database
  await DatabaseService.initialize();

  // Set preferred orientations
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Set status bar style for outdoor visibility
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const ShambaARApp());
}

class ShambaARApp extends StatelessWidget {
  const ShambaARApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ShambaAR',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const MainNavigationScreen(),
      routes: {
        '/ar-measure': (context) => const ARMeasureScreen(),
        '/ar-camera': (context) => const ARCameraScreen(),
        '/measurement-results': (context) => const MeasurementResultsScreen(),
        '/fence-calculator': (context) => const FenceCalculatorScreen(),
        '/title-deed': (context) => const TitleDeedMatcherScreen(),
        '/dispute-visualizer': (context) => const DisputeVisualizerScreen(),
        '/land-insights': (context) => const LandInsightsScreen(),
        '/saved-plots': (context) => const SavedPlotsScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const HomeDashboard(),
    const ARMeasureScreen(),
    const SavedPlotsScreen(),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Show disclaimer on first launch
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DisclaimerService.showIfNeeded(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: AppTheme.shadowColor,
              blurRadius: 8,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppTheme.primaryGreen,
          unselectedItemColor: AppTheme.highContrastText.withOpacity(0.5),
          selectedFontSize: 12,
          unselectedFontSize: 12,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              activeIcon: Icon(Icons.home, size: 28),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.camera_alt),
              activeIcon: Icon(Icons.camera_alt, size: 28),
              label: 'AR Measure',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.landscape),
              activeIcon: Icon(Icons.landscape, size: 28),
              label: 'Saved Plots',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.settings),
              activeIcon: Icon(Icons.settings, size: 28),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
