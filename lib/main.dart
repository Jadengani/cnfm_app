import 'package:flutter/material.dart';
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'config/constants.dart';
import 'screens/dashboard_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/inventory_log_screen.dart';
import 'screens/rack_map_screen.dart';
import 'screens/register_equipment_screen.dart';
import 'screens/login_screen.dart';
import 'screens/settings_screen.dart';
import 'services/app_state_service.dart';
import 'services/api_service.dart';
import 'app_drawer.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // These async operations must complete before the app can run.
  // This will cause a brief white screen on startup, which is the trade-off
  // for not having an in-app loading screen.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await AppStateService().loadPersistedData();

  // Restore user session if "Remember Me" was checked
  if (AppStateService().savedUsername != null) {
    ApiService.currentUser = AppStateService().savedUsername!;
    ApiService.isAdmin = AppStateService().savedIsAdmin;
  }

  runApp(const CfnmApp());
}

class CfnmApp extends StatelessWidget {
  const CfnmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CNFM',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          surface:   Color(kColorSurface),
          primary:   Color(kColorAccent),
          secondary: Color(kColorAccent2),
          error:     Color(kColorError),
          onSurface: Color(kColorText),
          onPrimary: Colors.white,
        ),
        scaffoldBackgroundColor: const Color(kColorBg),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(kColorSurface),
          foregroundColor: Color(kColorText),
          centerTitle: true,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          titleTextStyle: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(kColorText),
          ),
        ),
        cardTheme: CardThemeData(
          color: const Color(kColorSurface),
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          elevation: 4,
          shadowColor: Colors.black.withOpacity(0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: const Color(kColorBorder).withOpacity(0.5)),
          ),
        ),
        dividerColor: const Color(kColorBorder),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(kColorSurface2),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(kColorBorder)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(kColorBorder)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(kColorAccent), width: 2),
          ),
          labelStyle: const TextStyle(color: Color(kColorText2)),
          hintStyle: const TextStyle(color: Color(kColorText2)),
        ),
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: Color(kColorText)),
          bodySmall:  TextStyle(color: Color(kColorText2)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          height: 70,
          backgroundColor: const Color(kColorSurface),
          indicatorColor: const Color(kColorAccent).withOpacity(0.2),
          iconTheme: WidgetStateProperty.resolveWith<IconThemeData?>((Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Color(kColorAccent), size: 26);
            }
            return const IconThemeData(color: Color(kColorText2));
          }),
          labelTextStyle: WidgetStateProperty.resolveWith<TextStyle?>((Set<WidgetState> states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(
                color: Color(kColorAccent),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              );
            }
            return const TextStyle(color: Color(kColorText2), fontSize: 11);
          }),
        ),
        useMaterial3: true,
      ),
      home: AppStateService().savedUsername != null ? const MainShell() : const LoginScreen(),
    );
  }
}

class MainShell extends StatefulWidget {
  final AppScreen? initialScreen;
  const MainShell({super.key, this.initialScreen});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;
  StreamSubscription? _navSubscription;

  // Map AppScreen enum to an index for our lists.
  static const Map<AppScreen, int> _screenIndexMap = {
    AppScreen.dashboard: 0,
    AppScreen.scanner: 1,
    AppScreen.settings: 2,
    AppScreen.inventoryLog: 3,
    AppScreen.registerEquipment: 4,
    AppScreen.rackMap: 5,
  };

  @override
  void initState() {
    super.initState();
    // If an initial screen is passed (e.g., from the drawer), set the active index.
    if (widget.initialScreen != null) {
      _idx = _screenIndexMap[widget.initialScreen] ?? 0;
    }

    // Listen for navigation requests from the AppDrawer
    _navSubscription = AppStateService().mainShellNavigationStream.listen((screen) {
      final index = _screenIndexMap[screen];
      if (index != null && index != _idx) {
        setState(() {
          _idx = index;
        });
      }
    });
  }

  @override
  void dispose() {
    // Clean up the stream subscription
    _navSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Determine which bottom nav item is selected. If the current screen is not
    // one of the three main bottom bar items, default to selecting 'Dashboard'.
    final int bottomNavIndex = (_idx >= 0 && _idx <= 2) ? _idx : 0;

    return Scaffold(
      // The MainShell's Scaffold only provides the body and the bottom navigation bar.
      // The AppBar and Drawer are provided by the individual screen widgets inside the body.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: _idx,
        children: [
          const DashboardScreen(),
          _idx == 1 ? const ScannerScreen() : const SizedBox(),
          const SettingsScreen(),
          const InventoryLogScreen(),
          const RegisterEquipmentScreen(),
          const RackMapScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: bottomNavIndex,
        onDestinationSelected: (i) {
          setState(() => _idx = i);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_outlined),
            selectedIcon: Icon(Icons.qr_code_scanner),
            label: 'Scanner',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
