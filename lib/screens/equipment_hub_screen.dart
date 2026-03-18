import 'package:flutter/material.dart';
import '../config/constants.dart';

class EquipmentDefinition {
  final String title;
  final String description;
  final IconData icon;

  const EquipmentDefinition(this.title, this.description, this.icon);
}

class EquipmentHubScreen extends StatefulWidget {
  const EquipmentHubScreen({super.key});

  @override
  State<EquipmentHubScreen> createState() => _EquipmentHubScreenState();
}

class _EquipmentHubScreenState extends State<EquipmentHubScreen> {
  final _searchCtrl = TextEditingController();
  
  // Static list of data center equipment definitions
  static const List<EquipmentDefinition> _definitions = [
    EquipmentDefinition(
      'Server', 
      'A high-performance computer that provides services, data, or resources to other computers (clients) over a network. In data centers, these are often rack-mounted.',
      Icons.storage
    ),
    EquipmentDefinition(
      'Network Switch', 
      'A networking device that connects devices on a computer network by using packet switching to receive and forward data to the destination device.',
      Icons.hub
    ),
    EquipmentDefinition(
      'Router', 
      'A device that forwards data packets between computer networks. Routers perform the traffic directing functions on the Internet.',
      Icons.router
    ),
    EquipmentDefinition(
      'Patch Panel', 
      'A mounted hardware assembly containing ports used to connect and manage incoming and outgoing LAN cables, allowing for flexible routing of circuits.',
      Icons.grid_on
    ),
    EquipmentDefinition(
      'Firewall', 
      'A network security device that monitors and filters incoming and outgoing network traffic based on an organization\'s previously established security policies.',
      Icons.security
    ),
    EquipmentDefinition(
      'UPS (Uninterruptible Power Supply)', 
      'An electrical apparatus that provides emergency power to a load when the input power source or mains power fails.',
      Icons.battery_charging_full
    ),
    EquipmentDefinition(
      'PDU (Power Distribution Unit)', 
      'A device fitted with multiple outputs designed to distribute electric power, especially to racks of computers and networking equipment.',
      Icons.power
    ),
    EquipmentDefinition(
      'Server Rack / Cabinet', 
      'A standardized frame or enclosure for mounting multiple equipment modules (servers, switches, etc.). standard width is usually 19 inches.',
      Icons.dns
    ),
    EquipmentDefinition(
      'KVM Switch', 
      'Hardware that allows a user to control multiple computers from one or more sets of keyboards, video monitors, and mice.',
      Icons.keyboard
    ),
    EquipmentDefinition(
      'Cooling Unit (CRAC/CRAH)', 
      'Computer Room Air Conditioning units designed to maintain optimal temperature and humidity in the data center to prevent equipment overheating.',
      Icons.ac_unit
    ),
    EquipmentDefinition(
      'Cable Manager', 
      'Hardware designed to organize and route cables within a rack to ensure airflow is not obstructed and to make maintenance easier.',
      Icons.cable
    ),
  ];

  List<EquipmentDefinition> _filtered = [];

  @override
  void initState() {
    super.initState();
    _filtered = List.of(_definitions);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applyFilter() {
    final q = _searchCtrl.text.toLowerCase();
    setState(() {
      _filtered = _definitions.where((e) {
        return e.title.toLowerCase().contains(q) || 
               e.description.toLowerCase().contains(q);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(kColorBg),
      appBar: AppBar(
        title: const Text('Equipment Glossary'),
      ),
      body: Column(
        children: [
          _buildFilters(),
          Expanded(
            child: _filtered.isEmpty
                ? const Center(child: Text('No definitions found',
                      style: TextStyle(color: Color(kColorText2))))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) => EquipmentCard(
                      equipment: _filtered[i],
                      onTap: () => _showDetail(_filtered[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      color: const Color(kColorSurface),
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (_) => _applyFilter(),
        decoration: const InputDecoration(
          hintText: 'Search equipment definitions...',
          prefixIcon: Icon(Icons.search),
          isDense: true,
        ),
      ),
    );
  }

  void _showDetail(EquipmentDefinition e) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(kColorSurface),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        expand: false,
        builder: (_, ctrl) => ListView(
          controller: ctrl,
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: const Color(kColorBorder),
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Container(
                width: 80, height: 80,
                decoration: BoxDecoration(
                  color: const Color(kColorAccent).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(e.icon, color: const Color(kColorAccent), size: 40),
              ),
            ),
            const SizedBox(height: 20),
            Text(e.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(kColorText),
                    fontSize: 24,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            const Text('Definition', style: TextStyle(color: Color(kColorText2), fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(e.description,
                style: const TextStyle(color: Color(kColorText), fontSize: 15, height: 1.5)),
          ],
        ),
      ),
    );
  }
}

class EquipmentCard extends StatelessWidget {
  final EquipmentDefinition equipment;
  final VoidCallback onTap;

  const EquipmentCard({
    super.key,
    required this.equipment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(kColorAccent).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(equipment.icon, color: const Color(kColorAccent), size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(equipment.title,
                        style: const TextStyle(
                            color: Color(kColorText),
                            fontWeight: FontWeight.w600,
                            fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(equipment.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(kColorText2), fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
