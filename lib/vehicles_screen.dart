import 'package:flutter/material.dart';
import 'sidebar.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

class VehiclesScreen extends StatefulWidget {
  const VehiclesScreen({super.key});

  @override
  State<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends State<VehiclesScreen> {
  String activeTab = "PENDING";
  List<dynamic> allVehicles = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchAdminVehicles();
  }

  // --- HELPER: CLEAN IMAGE URL ---
  // ✅ FIXED: Now checks if rawPath is already a Cloudinary/External URL
  String getCleanImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return "";

    // If it's already a full URL (like Cloudinary), return it exactly as is
    if (rawPath.startsWith('http')) {
      return rawPath;
    }

    // Otherwise, treat it as a local path and attach the server base
    String base = AppConfig.apiUrl.replaceAll('/api', '');
    String cleanPath = rawPath.replaceAll('\\', '/');
    if (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }

    return "$base/$cleanPath";
  }

  Future<void> fetchAdminVehicles() async {
    setState(() => isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/vehicles/admin/all'),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          allVehicles = jsonDecode(response.body);
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      debugPrint("Error: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> updateVehicleStatus(String id, String newStatus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');

      final response = await http.put(
        Uri.parse('${AppConfig.apiUrl}/vehicles/admin/approve/$id'),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"status": newStatus}),
      );

      if (response.statusCode == 200) {
        fetchAdminVehicles();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Vehicle $newStatus successfully")),
        );
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/vehicles'),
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
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildControls(),
                          _buildTableHeader(),
                          Expanded(
                            child: isLoading
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF176F63),
                                    ),
                                  )
                                : Container(
                                    color: Colors.grey[350],
                                    child: _filterVehiclesByTab().isEmpty
                                        ? const Center(
                                            child: Text(
                                              "No vehicles found in this category.",
                                            ),
                                          )
                                        : ListView.builder(
                                            padding: const EdgeInsets.all(8),
                                            itemCount:
                                                _filterVehiclesByTab().length,
                                            itemBuilder: (context, index) {
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 8.0,
                                                ),
                                                child: _buildTableRow(
                                                  _filterVehiclesByTab()[index],
                                                ),
                                              );
                                            },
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

  List<dynamic> _filterVehiclesByTab() {
    if (activeTab == "APPROVED")
      return allVehicles.where((v) => v['status'] == 'Approved').toList();
    if (activeTab == "PENDING")
      return allVehicles.where((v) => v['status'] == 'Pending').toList();
    return allVehicles.where((v) => v['status'] == 'Rejected').toList();
  }

  Widget _buildTableHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.black, width: 1.5),
          bottom: BorderSide(color: Colors.black, width: 1.5),
        ),
      ),
      child: Row(
        children: const [
          Expanded(
            flex: 2,
            child: Text(
              "OWNER",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "LICENSE PLATE #",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "VEHICLE TYPE",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "DOCUMENTS",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "STATUS",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTIONS",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(dynamic vehicle) {
    String ownerName = vehicle['owner'] != null
        ? vehicle['owner']['name'].toString().toUpperCase()
        : "UNKNOWN";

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
              ownerName,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              vehicle['licenseNumber'] ?? "N/A",
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              vehicle['vehicleType'] ?? "N/A",
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: _buildGreenBtn(
                "VIEW DOCS",
                () => _showDocumentDialog(vehicle),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              vehicle['status'],
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _getStatusColor(vehicle['status']),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (vehicle['status'] == 'Pending') ...[
                  _buildGreenBtn(
                    "APPROVE",
                    () => updateVehicleStatus(vehicle['_id'], "Approved"),
                  ),
                  const SizedBox(width: 4),
                  _buildGreenBtn(
                    "REJECT",
                    () => updateVehicleStatus(vehicle['_id'], "Rejected"),
                  ),
                ] else ...[
                  _buildGreenBtn(
                    "ARCHIVE",
                    () => updateVehicleStatus(vehicle['_id'], "Rejected"),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showDocumentDialog(dynamic v) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Documents: ${v['licenseNumber']}"),
        content: SingleChildScrollView(
          child: Column(
            children: [
              const Text(
                "Proof of Ownership (OR/CR):",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Image.network(
                getCleanImageUrl(v['proofImagePath']),
                height: 250,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) => const Icon(
                  Icons.broken_image,
                  size: 50,
                  color: Colors.grey,
                ),
              ),
              const Divider(height: 30),
              const Text(
                "Vehicle Photo:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Image.network(
                getCleanImageUrl(v['carImagePath']),
                height: 250,
                fit: BoxFit.contain,
                errorBuilder: (c, e, s) => const Icon(
                  Icons.broken_image,
                  size: 50,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CLOSE"),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status == "Approved") return Colors.green[700]!;
    if (status == "Pending") return Colors.orange[800]!;
    return Colors.red;
  }

  Widget _buildGreenBtn(String label, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF176F63),
        minimumSize: const Size(80, 30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 10,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTabButton(String label) {
    bool isActive = activeTab == label;
    return GestureDetector(
      onTap: () => setState(() => activeTab = label),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black54,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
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
              Icon(Icons.directions_car_outlined, size: 40),
              SizedBox(width: 12),
              Text(
                "VEHICLE MANAGEMENT",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const Text(
            "ADMIN PANEL",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          _buildTabButton("APPROVED"),
          const SizedBox(width: 10),
          _buildTabButton("PENDING"),
          const SizedBox(width: 10),
          _buildTabButton("ARCHIVE"),
        ],
      ),
    );
  }
}
