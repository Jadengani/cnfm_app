import 'package:flutter/material.dart';
import 'config/constants.dart';
import 'screens/dashboard_screen.dart';
import 'screens/equipment_hub_screen.dart';
import 'screens/scanner_screen.dart';
import 'screens/inventory_log_screen.dart';
import 'screens/activity_log_screen.dart';
import 'screens/rack_map_screen.dart';
import 'screens/register_equipment_screen.dart';
import 'services/app_state_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Load any data saved from previous app sessions
  await AppStateService().loadPersistedData();

  runApp(const CfnmApp());
}

class CfnmApp extends StatelessWidget {
  const CfnmApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CFNM',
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
          titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(kColorText)),
        ),
        cardTheme: CardThemeData(
          color: const Color(kColorSurface),
          surfaceTintColor: Colors.transparent,
          margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(kColorBorder)),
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
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: Color(kColorAccent), size: 26);
            }
            return const IconThemeData(color: Color(kColorText2));
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const TextStyle(color: Color(kColorAccent), fontSize: 12, fontWeight: FontWeight.bold);
            }
            return const TextStyle(color: Color(kColorText2), fontSize: 11);
          }),
        ),
        useMaterial3: true,
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _idx = 0;
  late final PageController _pageController;
  final _registerScreenKey = GlobalKey<RegisterEquipmentScreenState>();

  late final List<Widget> _screens = [
    const DashboardScreen(),
    const EquipmentHubScreen(),
    const ScannerScreen(),
    const InventoryLogScreen(),
    const ActivityLogScreen(),
    const RackMapScreen(),
    RegisterEquipmentScreen(key: _registerScreenKey),
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _idx);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: PageView(
            controller: _pageController,
            onPageChanged: (i) {
              // If we are navigating away from the Register screen, reset it.
              if (_idx == 6 && i != 6) {
                _registerScreenKey.currentState?.resetScreen();
              }
              setState(() => _idx = i);
            },
            children: _screens,
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
        selectedIndex: _idx,
        onDestinationSelected: (i) {
          _pageController.animateToPage(i,
              duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined),       selectedIcon: Icon(Icons.dashboard),         label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined),     selectedIcon: Icon(Icons.inventory_2),       label: 'Equipment'),
          NavigationDestination(icon: Icon(Icons.qr_code_scanner_outlined), selectedIcon: Icon(Icons.qr_code_scanner),  label: 'Scanner'),
          NavigationDestination(icon: Icon(Icons.list_alt_outlined),        selectedIcon: Icon(Icons.list_alt),          label: 'Inventory'),
          NavigationDestination(icon: Icon(Icons.history_outlined),         selectedIcon: Icon(Icons.history),           label: 'Activity'),
          NavigationDestination(icon: Icon(Icons.dns_outlined),             selectedIcon: Icon(Icons.dns),               label: 'Rack\u00A0Map'),
          NavigationDestination(icon: Icon(Icons.add_box_outlined),         selectedIcon: Icon(Icons.add_box),           label: 'Register'),
        ],
      ),
    );
  }
}
