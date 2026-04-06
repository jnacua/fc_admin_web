import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'sidebar.dart';
import 'reports_screen.dart';
import 'config.dart';

// DATA MODEL FOR AUDIT LOG
class AuditLog {
  final String id;
  final String source; // Admin Name
  final String timestamp;
  final String module; // Action Type
  final String actions; // Short description
  final String details;

  AuditLog({
    required this.id,
    required this.source,
    required this.timestamp,
    required this.module,
    required this.actions,
    required this.details,
  });
}

class AuditTrailScreen extends StatefulWidget {
  const AuditTrailScreen({super.key});

  @override
  State<AuditTrailScreen> createState() => _AuditTrailScreenState();
}

class _AuditTrailScreenState extends State<AuditTrailScreen> {
  List<AuditLog> _auditLogs = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchAuditLogs();
  }

  // --- FETCH REAL LOGS FROM BACKEND ---
  Future<void> _fetchAuditLogs() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http
          .get(
            Uri.parse('${AppConfig.apiUrl}/audit'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _auditLogs = data.map((json) {
            return AuditLog(
              id: json['_id'] ?? '',
              source: (json['adminName'] ?? 'SYSTEM').toString().toUpperCase(),
              timestamp: json['timestamp'] != null
                  ? json['timestamp']
                        .toString()
                        .replaceFirst('T', '\n')
                        .substring(0, 16)
                  : 'N/A',
              module: (json['action'] ?? 'LOG').toString().toUpperCase(),
              actions: "PERFORMED ACTION",
              details: (json['details'] ?? 'No details provided')
                  .toString()
                  .toUpperCase(),
            );
          }).toList();
          _isLoading = false;
        });
      } else {
        debugPrint("Server Error: ${response.statusCode}");
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Fetch Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Logic for downloading CSV/PDF could go here
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Preparing download...")),
          );
        },
        backgroundColor: const Color(0xFF176F63),
        child: const Icon(Icons.download, color: Colors.white),
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/reports'),
          Expanded(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildControlsSection(),
                          _buildTableHeader(),
                          Expanded(
                            child: Container(
                              color: Colors.grey[350],
                              child: _isLoading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF176F63),
                                      ),
                                    )
                                  : RefreshIndicator(
                                      onRefresh: _fetchAuditLogs,
                                      child: ListView(
                                        padding: const EdgeInsets.all(8),
                                        children: _buildAuditTrailList(),
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAuditTrailList() {
    if (_auditLogs.isEmpty) {
      return [
        const Center(
          child: Padding(
            padding: EdgeInsets.all(40),
            child: Text(
              "NO AUDIT LOGS FOUND",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.black54,
              ),
            ),
          ),
        ),
      ];
    }

    List<Widget> widgets = _auditLogs.map((log) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8.0),
        child: _buildAuditRow(
          log.source,
          log.timestamp,
          log.module,
          log.actions,
          log.details,
        ),
      );
    }).toList();

    widgets.add(
      const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            "END OF LIST",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
        ),
      ),
    );

    return widgets;
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.manage_search, size: 40, color: Colors.black),
              SizedBox(width: 12),
              Text(
                "AUDIT TRAIL",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.refresh, size: 30),
            onPressed: _fetchAuditLogs,
          ),
        ],
      ),
    );
  }

  Widget _buildControlsSection() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          SizedBox(
            width: 300,
            height: 40,
            child: TextField(
              decoration: InputDecoration(
                hintText: "SEARCH LOGS",
                filled: true,
                fillColor: Colors.grey[200],
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Spacer(),
          _buildNavTab("ALL", false),
          const SizedBox(width: 8),
          _buildNavTab("INCIDENT", false),
          const SizedBox(width: 8),
          _buildNavTab("AUDIT TRAIL", true),
        ],
      ),
    );
  }

  Widget _buildNavTab(String label, bool isActive) {
    return GestureDetector(
      onTap: () {
        if (label != "AUDIT TRAIL") {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const ReportsScreen()),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(width: 1.5),
          bottom: BorderSide(width: 1.5),
        ),
      ),
      child: Row(
        children: const [
          Expanded(
            flex: 2,
            child: Text(
              "ADMIN",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "TIMESTAMP",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTION",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              "DETAILS",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAuditRow(
    String source,
    String timestamp,
    String module,
    String actions,
    String details,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              source,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              timestamp,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              module,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 12,
                color: Colors.blue,
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Text(
              details,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
