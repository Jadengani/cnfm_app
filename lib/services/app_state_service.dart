import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../app_drawer.dart';

/// A singleton service to manage shared application state and events.
class AppStateService {
  static final AppStateService _instance = AppStateService._internal();
  factory AppStateService() => _instance;
  AppStateService._internal();

  String? _lastGeneratedQrData;
  String? _savedUsername;
  bool _savedIsAdmin = false;

  /// Stores the data for the last successfully generated QR code to persist it
  /// across screen navigations and app restarts.
  String? get lastGeneratedQrData => _lastGeneratedQrData;

  set lastGeneratedQrData(String? value) {
    _lastGeneratedQrData = value;
    // Save to local storage so it persists when the app closes
    SharedPreferences.getInstance().then((prefs) {
      if (value != null) {
        prefs.setString('lastGeneratedQrData', value);
      } else {
        prefs.remove('lastGeneratedQrData');
      }
    });
  }

  /// Call this when the app starts (e.g., in main.dart) to load saved data.
  Future<void> loadPersistedData() async {
    final prefs = await SharedPreferences.getInstance();
    _lastGeneratedQrData = prefs.getString('lastGeneratedQrData');
    _savedUsername = prefs.getString('savedUsername');
    _savedIsAdmin = prefs.getBool('savedIsAdmin') ?? false;
  }

  String? get savedUsername => _savedUsername;
  bool get savedIsAdmin => _savedIsAdmin;

  // Saves the user's login session to local storage so they remain logged in
  // even after closing and reopening the app.
  Future<void> saveLogin(String username, bool isAdmin) async {
    _savedUsername = username;
    _savedIsAdmin = isAdmin;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('savedUsername', username);
    await prefs.setBool('savedIsAdmin', isAdmin);
  }

  // Clears the saved login session from local storage.
  // Called during the sign-out process.
  Future<void> clearLogin() async {
    _savedUsername = null;
    _savedIsAdmin = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('savedUsername');
    await prefs.remove('savedIsAdmin');
  }

  final _equipmentStreamController = StreamController<void>.broadcast();
  final _mainShellNavStreamController = StreamController<AppScreen>.broadcast();

  /// A stream that emits an event whenever the equipment list is modified.
  /// Widgets can listen to this stream to refresh their data.
  Stream<void> get equipmentUpdatedStream => _equipmentStreamController.stream;

  /// A stream that tells the MainShell to navigate to a different screen.
  Stream<AppScreen> get mainShellNavigationStream => _mainShellNavStreamController.stream;

  /// Notifies the MainShell to switch to the specified screen.
  /// Used extensively by the AppDrawer.
  void navigateToInMainShell(AppScreen screen) {
    _mainShellNavStreamController.add(screen);
  }

  /// Notifies listeners that the equipment data has changed.
  void notifyEquipmentUpdated() {
    _equipmentStreamController.add(null);
  }

  /// Call this when the app is disposed to avoid memory leaks.
  void dispose() {
    _equipmentStreamController.close();
    _mainShellNavStreamController.close();
  }
}