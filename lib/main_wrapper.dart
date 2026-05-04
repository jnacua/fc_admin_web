import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:ui';
import 'config.dart';
import 'reports_screen.dart';

class MainWrapper extends StatefulWidget {
  final Widget child;
  const MainWrapper({super.key, required this.child});

  @override
  State<MainWrapper> createState() => _MainWrapperState();
}

class _MainWrapperState extends State<MainWrapper> {
  late IO.Socket socket;

  // Map to store emergency type icons and colors
  final Map<String, Map<String, dynamic>> _emergencyConfigs = {
    "Medical Emergency": {"icon": Icons.local_hospital, "color": Colors.red},
    "Fire Emergency": {"icon": Icons.fire_extinguisher, "color": Colors.orange},
    "Security Threat": {"icon": Icons.security, "color": Colors.red},
    "Accident": {"icon": Icons.car_crash, "color": Colors.orange},
    "Natural Disaster": {"icon": Icons.tornado, "color": Colors.blue},
    "Heart Attack": {"icon": Icons.favorite, "color": Colors.red},
    "Stroke": {"icon": Icons.bloodtype, "color": Colors.red},
    "Difficulty Breathing": {"icon": Icons.air, "color": Colors.blue},
    "Severe Bleeding": {"icon": Icons.bloodtype, "color": Colors.red},
    "Unconscious Person": {"icon": Icons.person_off, "color": Colors.red},
    "Seizure": {"icon": Icons.broken_image, "color": Colors.red},
    "Choking": {"icon": Icons.restaurant, "color": Colors.orange},
    "Drowning": {"icon": Icons.water, "color": Colors.blue},
    "Electric Shock": {"icon": Icons.flash_on, "color": Colors.red},
    "Carbon Monoxide Poisoning": {
      "icon": Icons.smoke_free,
      "color": Colors.grey
    },
    "Assault": {"icon": Icons.sports_mma, "color": Colors.red},
    "Theft / Robbery": {"icon": Icons.lock, "color": Colors.red},
    "Active Shooter": {"icon": Icons.warning, "color": Colors.red},
    "Suspicious Person": {"icon": Icons.person_search, "color": Colors.orange},
    "Vandalism": {"icon": Icons.broken_image, "color": Colors.orange},
    "Structure Fire": {
      "icon": Icons.local_fire_department,
      "color": Colors.red
    },
    "Wildfire": {"icon": Icons.forest, "color": Colors.orange},
    "Gas Leak": {"icon": Icons.science, "color": Colors.orange},
    "Flooding": {"icon": Icons.water_damage, "color": Colors.blue},
    "Earthquake": {"icon": Icons.terrain, "color": Colors.orange},
    "Typhoon / Storm": {"icon": Icons.cloud, "color": Colors.blue},
    "Landslide": {"icon": Icons.landscape, "color": Colors.brown},
    "Power Outage": {"icon": Icons.electric_bolt, "color": Colors.grey},
    "Domestic Disturbance": {"icon": Icons.home_work, "color": Colors.orange},
    "Child in Danger": {"icon": Icons.child_care, "color": Colors.red},
    "Elderly Fall": {"icon": Icons.elderly, "color": Colors.orange},
    "Missing Person": {"icon": Icons.person_search, "color": Colors.orange},
    "Suicide Threat": {"icon": Icons.help_outline, "color": Colors.red},
  };

  IconData _getEmergencyIcon(String emergencyType) {
    final config = _emergencyConfigs[emergencyType];
    return config?["icon"] ?? Icons.warning;
  }

  Color _getEmergencyColor(String emergencyType) {
    final config = _emergencyConfigs[emergencyType];
    return config?["color"] ?? Colors.red;
  }

  String _getEmergencyDisplayName(String emergencyType) {
    if (emergencyType == "Emergency Alert" || emergencyType.isEmpty) {
      return "⚠️ UNKNOWN ALERT";
    }
    return emergencyType.toUpperCase();
  }

  @override
  void initState() {
    super.initState();
    _initSocket();
  }

  Future<void> _initSocket() async {
    debugPrint('⏳ WAKING UP SERVER AT: ${AppConfig.baseUrl}');

    try {
      await http
          .get(Uri.parse(AppConfig.baseUrl))
          .timeout(const Duration(seconds: 5));
    } catch (_) {}

    socket = IO.io(
      AppConfig.baseUrl,
      IO.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .enableForceNew()
          .enableAutoConnect()
          .setReconnectionAttempts(15)
          .setReconnectionDelay(5000)
          .build(),
    );

    socket.onConnect((_) {
      debugPrint('🚀 [SUCCESS] ADMIN SOCKET CONNECTED: ${socket.id}');
      _showStatus("System Online: Connected to Emergency Server");
    });

    socket.onConnectError(
      (data) => debugPrint('❌ [ERROR] SOCKET CONNECTION FAILED: $data'),
    );

    socket.on('connect_timeout', (data) => debugPrint('⌛ [TIMEOUT]: $data'));

    socket.on('error', (data) => debugPrint('⚠️ [SOCKET ERROR]: $data'));

    socket.onDisconnect(
      (reason) => debugPrint('🔌 SOCKET DISCONNECTED: $reason'),
    );

    socket.on('new-panic-alert', (data) {
      debugPrint('🚨 NEW PANIC ALERT RECEIVED: $data');
      debugPrint('📦 Data keys: ${data.keys}');

      final String? emergencyType = data['emergencyType'] ??
          data['emergency_type'] ??
          data['type'] ??
          'Emergency Alert';

      debugPrint('🚨 Emergency type extracted: $emergencyType');

      Map<String, dynamic> enrichedData = Map.from(data);
      enrichedData['emergencyType'] = emergencyType;

      _showPanicPopup(enrichedData);
    });
  }

  void _showStatus(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF66BB8A),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showPanicPopup(Map<String, dynamic> data) {
    final String? panicId = data['_id'] ?? data['id'] ?? data['panicId'];

    if (panicId == null || panicId == 'null') {
      debugPrint('❌ ERROR: No valid panic ID found in data: $data');
      _showStatus("Error: Invalid panic data received");
      return;
    }

    final String emergencyType = data['emergencyType'] ?? 'Emergency Alert';
    final IconData emergencyIcon = _getEmergencyIcon(emergencyType);
    final Color emergencyColor = _getEmergencyColor(emergencyType);
    final String displayType = _getEmergencyDisplayName(emergencyType);

    debugPrint('✅ Extracted Panic ID: $panicId');
    debugPrint('🚨 Emergency Type: $emergencyType');

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: "Emergency",
      barrierColor: Colors.black.withOpacity(0.7),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, anim1, anim2) => const SizedBox(),
      transitionBuilder: (context, anim1, anim2, child) {
        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: ScaleTransition(
            scale: CurvedAnimation(parent: anim1, curve: Curves.elasticOut),
            child: AlertDialog(
              backgroundColor: const Color(0xFFB71C1C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
                side: const BorderSide(color: Colors.white24, width: 2),
              ),
              title: Column(
                children: [
                  Icon(
                    Icons.report_problem_rounded,
                    color: Colors.white,
                    size: 60,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    "EMERGENCY SIGNAL",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: emergencyColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: emergencyColor, width: 2),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(emergencyIcon, color: Colors.white, size: 22),
                        const SizedBox(width: 10),
                        Text(
                          displayType,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      (data['userName'] ?? data['name'] ?? 'Unknown Resident')
                          .toUpperCase(),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_on,
                          color: Colors.white70, size: 18),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          data['blockLot'] ??
                              data['houseNo'] ??
                              'No Address Provided',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFFB71C1C),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 0,
                      ),
                      onPressed: () =>
                          _openMap(data['latitude'], data['longitude']),
                      icon: const Icon(Icons.map_rounded),
                      label: const Text(
                        "VIEW ON MAP",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actionsPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 20,
              ),
              actions: [
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text(
                          "IGNORE",
                          style: TextStyle(
                            color: Colors.white60,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2E7D32),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: () => _resolvePanic(panicId),
                        child: const Text(
                          "RESOLVE",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openMap(dynamic lat, dynamic lng) async {
    if (lat == null || lng == null) return;
    final String googleUrl =
        "https://www.google.com/maps/search/?api=1&query=$lat,$lng";
    final Uri url = Uri.parse(googleUrl);

    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _resolvePanic(String id) async {
    if (id == null || id.isEmpty || id == 'null') {
      debugPrint('❌ ERROR: Invalid panic ID: $id');
      _showStatus("Error: Invalid panic ID");
      return;
    }

    debugPrint('🔧 Resolving panic with ID: $id');

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null) {
        debugPrint('❌ ERROR: No auth token found');
        _showStatus("Error: Not authenticated");
        return;
      }

      final response = await http.patch(
        Uri.parse('${AppConfig.apiUrl}/panic/resolve/$id'),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      debugPrint('📡 Resolve response status: ${response.statusCode}');

      if (response.statusCode == 200) {
        debugPrint('✅ Panic resolved successfully');
        if (!mounted) return;
        Navigator.pop(context);

        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const ReportsScreen()),
        );

        _showStatus("Emergency Resolved. Viewing in Reports.");
      } else {
        debugPrint('❌ Failed to resolve panic: ${response.body}');
        _showStatus("Error: Could not resolve emergency");
      }
    } catch (e) {
      debugPrint("❌ Resolve error: $e");
      _showStatus("Error: Network issue");
    }
  }

  @override
  void dispose() {
    socket.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: widget.child);
  }
}
