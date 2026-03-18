/// Base URL of your CFNM PHP server.
///
/// • Chrome / web      → localhost
/// • Android emulator  → use 10.0.2.2  (maps to host machine's localhost)
/// • Physical device   → use the computer's LAN IP, e.g. 192.168.1.10
/// • iOS simulator     → localhost works directly
//
// TODO: Change <YOUR_COMPUTER_IP> to your actual PC IP (e.g. 192.168.1.5) if connecting from a real phone.
const String kBaseUrl = 'http://<YOUR_COMPUTER_IP>/CFNM'; 

// API endpoints
const String kApiEquipment = '$kBaseUrl/api/equipment.php';
const String kApiScan      = '$kBaseUrl/api/scan.php';
const String kApiInventory = '$kBaseUrl/api/inventory.php';
const String kApiActivity  = '$kBaseUrl/api/activity.php';
const String kApiRooms     = '$kBaseUrl/api/rooms.php';
const String kApiQr        = '$kBaseUrl/api/qr.php';

// Theme colors (matching the dark web UI)
const int kColorBg       = 0xFF0D1117;
const int kColorSurface  = 0xFF161B22;
const int kColorSurface2 = 0xFF1C2333;
const int kColorAccent   = 0xFF1F6FEB;
const int kColorAccent2  = 0xFF388BFD;
const int kColorPurple   = 0xFF8957E5;
const int kColorText     = 0xFFE6EDF3;
const int kColorText2    = 0x99E6EDF3;
const int kColorBorder   = 0xFF30363D;
const int kColorSuccess  = 0xFF3FB950;
const int kColorWarning  = 0xFFD29922;
const int kColorError    = 0xFFF85149;
