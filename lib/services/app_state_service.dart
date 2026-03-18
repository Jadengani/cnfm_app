import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

/// A singleton service to manage shared application state and events.
class AppStateService {
  static final AppStateService _instance = AppStateService._internal();
  factory AppStateService() => _instance;
  AppStateService._internal();

  String? _lastGeneratedQrData;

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
  }

  final _equipmentStreamController = StreamController<void>.broadcast();

  /// A stream that emits an event whenever the equipment list is modified.
  /// Widgets can listen to this stream to refresh their data.
  Stream<void> get equipmentUpdatedStream => _equipmentStreamController.stream;

  /// Notifies listeners that the equipment data has changed.
  void notifyEquipmentUpdated() {
    _equipmentStreamController.add(null);
  }

  /// Call this when the app is disposed to avoid memory leaks.
  void dispose() {
    _equipmentStreamController.close();
  }
}