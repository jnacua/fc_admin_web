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

  @override
  void initState() {
    super.initState();
    _initSocket();
  }

  Future<void> _initSocket() async {
    debugPrint('⏳ WAKING UP SERVER AT: ${AppConfig.baseUrl}');

    // ✅ HTTP Wake-up call for Render Free Tier to minimize timeouts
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

    // ✅ Standard way to listen for timeout events in this library
    socket.on('connect_timeout', (data) => debugPrint('⌛ [TIMEOUT]: $data'));

    socket.on('error', (data) => debugPrint('⚠️ [SOCKET ERROR]: $data'));

    socket.onDisconnect(
      (reason) => debugPrint('🔌 SOCKET DISCONNECTED: $reason'),
    );

    socket.on('new-panic-alert', (data) {
      debugPrint('🚨 NEW PANIC ALERT RECEIVED: $data');
      _showPanicPopup(data);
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
    // ✅ DEBUG: Print the entire data object to see what fields are available
    debugPrint('📦 PANIC DATA RECEIVED: $data');
    debugPrint('🔍 Data keys: ${data.keys}');

    // ✅ Extract ID from different possible field names
    final String? panicId = data['_id'] ?? data['id'] ?? data['panicId'];

    if (panicId == null || panicId == 'null') {
      debugPrint('❌ ERROR: No valid panic ID found in data: $data');
      _showStatus("Error: Invalid panic data received");
      return;
    }

    debugPrint('✅ Extracted Panic ID: $panicId');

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
              title: const Column(
                children: [
                  Icon(
                    Icons.report_problem_rounded,
                    color: Colors.white,
                    size: 70,
                  ),
                  SizedBox(height: 10),
                  Text(
                    "EMERGENCY SIGNAL",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (data['userName'] ?? data['name'] ?? 'Unknown Resident')
                        .toUpperCase(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "📍 ${data['blockLot'] ?? data['houseNo'] ?? 'No Address Provided'}",
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 55,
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
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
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
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        // ✅ Pass the extracted panicId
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
    // ✅ Validate ID before making the request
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
        Navigator.pop(context); // Close popup

        // ✅ AUTO-NAVIGATE to Reports Screen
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
