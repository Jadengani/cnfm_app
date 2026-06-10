import 'package:flutter/material.dart';
import 'config/constants.dart';
import 'main.dart';
import 'screens/settings_screen.dart';
import 'screens/login_screen.dart';
import 'screens/inventory_log_screen.dart';
import 'screens/export_qr_screen.dart';
import 'screens/register_equipment_screen.dart';
import 'screens/rack_map_screen.dart';
import 'services/app_state_service.dart';
import 'services/api_service.dart';

// Enum defining all the main screens accessible via the drawer.
// Add a new enum value here if you create a new main screen.
enum AppScreen { dashboard, scanner, exportQr, inventoryLog, registerEquipment, rackMap, settings }

class AppDrawer extends StatelessWidget {
  final AppScreen? currentScreen;

  const AppDrawer({super.key, this.currentScreen});

  @override
  Widget build(BuildContext context) {
    final String initial = ApiService.currentUser.isNotEmpty ? ApiService.currentUser[0].toUpperCase() : '?';
    final Color avatarColor = Colors.primaries[ApiService.currentUser.hashCode % Colors.primaries.length];

    return Drawer(
      backgroundColor: const Color(kColorSurface),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DrawerHeader(
            // Styling for the top section of the drawer (Avatar + App Name)
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(kColorSurface2),
                  Color(kColorSurface),
                ],
              ),
              border: Border(bottom: BorderSide(color: Color(kColorBorder))),
            ),
            margin: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // User profile section
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: avatarColor.withOpacity(0.2),
                      child: Text(
                        initial,
                        style: TextStyle(
                          color: avatarColor,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ApiService.currentUser,
                        style: const TextStyle(color: Color(kColorText), fontSize: 14, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('CNFM', style: TextStyle(color: Color(kColorText), fontSize: 24, fontWeight: FontWeight.bold)),
                const Text('Inventory Management System', style: TextStyle(color: Color(kColorText2), fontSize: 14)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              // List of navigation links. 
              // Add a new `_buildItem` line here to add a new screen to the menu.
              children: [
                _buildItem(context, 'Dashboard', Icons.dashboard_outlined, AppScreen.dashboard, const MainShell()),
                _buildItem(context, 'QR Codes Export', Icons.qr_code_2_outlined, AppScreen.exportQr, const ExportQrScreen()),
                _buildItem(context, 'Inventory Log', Icons.list_alt_outlined, AppScreen.inventoryLog, const InventoryLogScreen()),
                _buildItem(context, 'Register Equipment', Icons.add_box_outlined, AppScreen.registerEquipment, const RegisterEquipmentScreen()),
                _buildItem(context, 'Rack Map', Icons.dns_outlined, AppScreen.rackMap, const RackMapScreen()),
                _buildItem(context, 'Settings', Icons.settings_outlined, AppScreen.settings, const SettingsScreen()),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(kColorBorder)),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 24), // Extra bottom padding for safe area
            // Logout Button
            child: ListTile(
              leading: const Icon(Icons.logout, color: Color(kColorError)),
              title: const Text('Sign Out', style: TextStyle(color: Color(kColorError), fontWeight: FontWeight.bold)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              // Action triggered when Sign Out is tapped
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    backgroundColor: const Color(kColorSurface),
                    title: const Text('Sign Out', style: TextStyle(color: Color(kColorText))),
                    content: const Text('Are you sure you want to sign out?', style: TextStyle(color: Color(kColorText2))),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('Cancel', style: TextStyle(color: Color(kColorText2))),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: const Color(kColorError)),
                        onPressed: () => Navigator.pop(ctx, true),
                        child: const Text('Sign Out', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );
                if (confirm != true) return;

                await AppStateService().clearLogin();
                if (!context.mounted) return;
                
                // Navigate to the Login screen and clear the navigation stack
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Helper method to build an individual navigation list item.
  // Change padding, colors, or border radius here to alter the menu item style.
  Widget _buildItem(BuildContext context, String title, IconData icon, AppScreen screenEnum, Widget screenWidget) {
    final isSelected = currentScreen == screenEnum;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.0),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? const Color(kColorAccent) : const Color(kColorText2)),
        title: Text(title, style: TextStyle(color: isSelected ? const Color(kColorAccent) : const Color(kColorText), fontSize: 15, fontWeight: FontWeight.w500)),
        selected: isSelected,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        selectedTileColor: const Color(kColorAccent).withOpacity(0.1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        onTap: () {
          Navigator.pop(context); // Close the drawer
          if (isSelected) return; // Do nothing if the screen is already active

          // If navigating to Export QR, push it as a new route since it's a standalone utility screen
          if (screenEnum == AppScreen.exportQr) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => screenWidget));
            return;
          }

          // All main screens are managed by the MainShell's IndexedStack.
          // We just need to tell it which screen to show.
          AppStateService().navigateToInMainShell(screenEnum);

          // If we are on a screen that was pushed on top (like an admin panel),
          // pop back to the MainShell to reveal the change.
          Navigator.popUntil(context, (route) => route.isFirst);
        },
      ),
    );
  }
}