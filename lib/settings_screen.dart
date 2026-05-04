import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'sidebar.dart';
import 'config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Admin Info Controllers
  final TextEditingController _adminNameController = TextEditingController(
    text: "Admin User",
  );
  final TextEditingController _adminEmailController = TextEditingController(
    text: "admin@fcapp.com",
  );
  final TextEditingController _visionController = TextEditingController(
    text:
        "Empowering our community through seamless digital accessibility and reliable service management.",
  );

  // Billing Rates Controllers
  final TextEditingController _waterRateController = TextEditingController();
  final TextEditingController _monthlyDuesController = TextEditingController();

  // Fixed Penalty Settings Controllers
  final TextEditingController _penaltyAmountController =
      TextEditingController();
  final TextEditingController _penaltyDaysController = TextEditingController();

  // Water Rate History
  List<Map<String, dynamic>> _waterRateHistory = [];

  // Facilities Management - From Backend API
  List<dynamic> _facilities = [];
  bool _isLoadingFacilities = false;

  // Add Facility Dialog Controllers
  final TextEditingController _facilityNameController = TextEditingController();
  final TextEditingController _facilityPriceController =
      TextEditingController();
  final TextEditingController _facilityCapacityController =
      TextEditingController();

  // Block and Lot Management - From Backend API
  List<dynamic> _blocksAndLots = [];
  bool _isLoadingBlocks = false;
  bool _isBlockLotExpanded = false;

  // Track expanded blocks
  Set<String> _expandedBlocks = {};

  // Add Block/Lot Controllers
  final TextEditingController _blockNameController = TextEditingController();
  final TextEditingController _lotNumberController = TextEditingController();
  String _selectedBlockForLot = "";
  String _selectedBlockIdForLot = "";

  @override
  void initState() {
    super.initState();
    _loadStoredSettings();
    _loadWaterRateHistory();
    _fetchFacilities();
  }

  // Load values from SharedPreferences
  Future<void> _loadStoredSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _waterRateController.text = prefs.getString('water_rate') ?? "25.00";
      _monthlyDuesController.text = prefs.getString('monthly_dues') ?? "300.00";
      _penaltyAmountController.text = prefs.getString('penalty_amount') ?? "50";
      _penaltyDaysController.text = prefs.getString('penalty_days') ?? "25";
    });
  }

  // Load Water Rate History
  Future<void> _loadWaterRateHistory() async {
    final prefs = await SharedPreferences.getInstance();
    String? historyJson = prefs.getString('water_rate_history');
    if (historyJson != null) {
      setState(() {
        _waterRateHistory =
            List<Map<String, dynamic>>.from(jsonDecode(historyJson));
      });
    }
  }

  // Save Water Rate with History
  Future<void> _saveWaterRateWithHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final newRate = double.tryParse(_waterRateController.text) ?? 0.0;
    final currentRate =
        double.tryParse(prefs.getString('water_rate') ?? "0") ?? 0.0;

    if (newRate != currentRate && newRate > 0) {
      final historyEntry = {
        'rate': newRate,
        'date': DateTime.now().toIso8601String(),
        'changedBy': _adminNameController.text,
      };

      _waterRateHistory.insert(0, historyEntry);

      if (_waterRateHistory.length > 10) {
        _waterRateHistory = _waterRateHistory.sublist(0, 10);
      }

      await prefs.setString(
          'water_rate_history', jsonEncode(_waterRateHistory));
    }

    await prefs.setString('water_rate', _waterRateController.text);
  }

  // Apply a historical rate to the current water rate
  void _applyHistoricalRate(double rate) {
    setState(() {
      _waterRateController.text = rate.toStringAsFixed(2);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            "Rate changed to ₱${rate.toStringAsFixed(2)}. Click PUBLISH CHANGES to save."),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Save monthly dues to backend
  Future<void> _saveMonthlyDuesToBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.put(
        Uri.parse('${AppConfig.apiUrl}/settings/monthly_dues'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'value': _monthlyDuesController.text}),
      );

      if (response.statusCode == 200) {
        debugPrint(
            "✅ Monthly dues saved to backend: ${_monthlyDuesController.text}");
      } else {
        debugPrint("❌ Failed to save to backend: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("❌ Error saving to backend: $e");
    }
  }

  // Save penalty settings to backend
  Future<void> _savePenaltySettingsToBackend() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.put(
        Uri.parse('${AppConfig.apiUrl}/settings/penalty/settings'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'penaltyAmount': _penaltyAmountController.text,
          'penaltyDays': _penaltyDaysController.text,
        }),
      );

      if (response.statusCode == 200) {
        debugPrint("✅ Penalty settings saved to backend");
      } else {
        debugPrint("❌ Failed to save penalty settings: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("❌ Error saving penalty settings: $e");
    }
  }

  // ================= FACILITIES MANAGEMENT (BACKEND API) =================

  Future<void> _fetchFacilities() async {
    setState(() => _isLoadingFacilities = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/facilities/all'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        setState(() {
          _facilities = json.decode(response.body);
          _isLoadingFacilities = false;
        });
      } else {
        setState(() => _isLoadingFacilities = false);
      }
    } catch (e) {
      debugPrint("Fetch Facilities Error: $e");
      if (mounted) setState(() => _isLoadingFacilities = false);
    }
  }

  Future<void> _addFacility() async {
    if (_facilityNameController.text.isEmpty ||
        _facilityPriceController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter facility name and price")),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.post(
        Uri.parse('${AppConfig.apiUrl}/facilities/add'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "name": _facilityNameController.text,
          "price": double.tryParse(_facilityPriceController.text) ?? 0.0,
          "capacity": int.tryParse(_facilityCapacityController.text) ?? 0,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _facilityNameController.clear();
        _facilityPriceController.clear();
        _facilityCapacityController.clear();
        await _fetchFacilities();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Facility added successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Failed to add facility: ${response.statusCode}")),
        );
      }
    } catch (e) {
      debugPrint("Add Facility Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error adding facility")),
      );
    }
  }

  Future<void> _deleteFacility(String id, String name) async {
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("DELETE FACILITY",
                style: TextStyle(fontWeight: FontWeight.bold)),
            content:
                Text("Are you sure you want to delete '$name' permanently?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child:
                    const Text("CANCEL", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child:
                    const Text("DELETE", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.delete(
        Uri.parse('${AppConfig.apiUrl}/facilities/delete/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        await _fetchFacilities();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$name deleted successfully")),
        );
      }
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  Future<void> _updateFacility(
      String id, String currentPrice, String currentCapacity) async {
    final TextEditingController priceController =
        TextEditingController(text: currentPrice);
    final TextEditingController capacityController =
        TextEditingController(text: currentCapacity);

    bool? updated = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 450,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF176F63),
                    child: Icon(Icons.edit, color: Colors.white),
                  ),
                  const SizedBox(width: 15),
                  const Text("EDIT FACILITY",
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 20),
              _buildModernTextField("Rate per Hour (₱)", priceController,
                  Icons.payments_outlined),
              const SizedBox(height: 20),
              _buildModernTextField(
                  "Capacity (PAX)", capacityController, Icons.people_outline),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text("CANCEL",
                        style: TextStyle(
                            color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 15),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF176F63),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: () async {
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        final token = prefs.getString('auth_token') ??
                            prefs.getString('jwt_token');

                        final response = await http.patch(
                          Uri.parse(
                              '${AppConfig.apiUrl}/facilities/update/$id'),
                          headers: {
                            'Authorization': 'Bearer $token',
                            'Content-Type': 'application/json'
                          },
                          body: jsonEncode({
                            "price":
                                double.tryParse(priceController.text) ?? 0.0,
                            "capacity":
                                int.tryParse(capacityController.text) ?? 0,
                          }),
                        );

                        if (response.statusCode == 200) {
                          Navigator.pop(context, true);
                        }
                      } catch (e) {
                        debugPrint("Update Error: $e");
                      }
                    },
                    child: const Text("SAVE CHANGES",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (updated == true) {
      await _fetchFacilities();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Facility updated successfully!"),
            backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _uploadFacilityImage(String facilityId) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result == null) return;

      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.apiUrl}/facilities/upload-image/$facilityId'),
      );

      request.headers['Authorization'] = 'Bearer $token';

      if (result.files.first.bytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'facilityImage',
          result.files.first.bytes!,
          filename: result.files.first.name,
        ));
      } else if (result.files.first.path != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'facilityImage',
          result.files.first.path!,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        await _fetchFacilities();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Facility image uploaded successfully!")),
        );
      }
    } catch (e) {
      debugPrint("Upload Image Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error uploading image")),
      );
    }
  }

  Widget _buildModernTextField(
      String label, TextEditingController controller, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Colors.black54)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: const Color(0xFF176F63)),
            filled: true,
            fillColor: Colors.grey[100],
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  void _showAddFacilityDialog() {
    _facilityNameController.clear();
    _facilityPriceController.clear();
    _facilityCapacityController.clear();

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 500,
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Color(0xFF176F63),
                    child: Icon(Icons.add_business, color: Colors.white),
                  ),
                  const SizedBox(width: 15),
                  const Text("ADD NEW FACILITY",
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 10),
              const Text("Add a new bookable facility for residents.",
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
              const Divider(height: 30),
              TextField(
                controller: _facilityNameController,
                decoration: const InputDecoration(
                  labelText: "Facility Name",
                  hintText: "e.g., Clubhouse, Basketball Court",
                  prefixIcon: Icon(Icons.storefront),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _facilityPriceController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Rate per Hour (₱)",
                  hintText: "e.g., 500",
                  prefixIcon: Icon(Icons.payments),
                  border: OutlineInputBorder(),
                  prefixText: "₱ ",
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _facilityCapacityController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: "Capacity (optional)",
                  hintText: "e.g., 50",
                  prefixIcon: Icon(Icons.people),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("CANCEL",
                        style: TextStyle(
                            color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 15),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      _addFacility();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF176F63),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text("ADD FACILITY",
                        style: TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ================= BLOCK AND LOT MANAGEMENT (BACKEND API) =================

  Future<void> _fetchBlocksAndLots() async {
    setState(() => _isLoadingBlocks = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/blocks/all'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        setState(() {
          _blocksAndLots = json.decode(response.body);
          _isLoadingBlocks = false;
        });
      } else {
        setState(() => _isLoadingBlocks = false);
      }
    } catch (e) {
      debugPrint("Fetch Blocks Error: $e");
      if (mounted) setState(() => _isLoadingBlocks = false);
    }
  }

  Future<void> _addBlock() async {
    if (_blockNameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter block name")),
      );
      return;
    }

    // Extract block number from name (e.g., "Block 1" -> "1")
    String blockNumber = _blockNameController.text
        .replaceAll('Block ', '')
        .replaceAll('block ', '')
        .trim();

    TextEditingController lotCountController = TextEditingController();

    final int? numberOfLots = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text("Number of Lots"),
        content: TextField(
          controller: lotCountController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: "How many lots in this block?",
            hintText: "e.g., 18",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text("CANCEL", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF176F63),
            ),
            onPressed: () {
              int? lots = int.tryParse(lotCountController.text);
              if (lots != null && lots > 0) {
                Navigator.pop(context, lots);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text("Please enter a valid number of lots")),
                );
              }
            },
            child: const Text("ADD BLOCK"),
          ),
        ],
      ),
    );

    if (numberOfLots == null) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.post(
        Uri.parse('${AppConfig.apiUrl}/blocks/add'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "blockNumber": blockNumber,
          "numberOfLots": numberOfLots,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _blockNameController.clear();
        await _fetchBlocksAndLots();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Block added successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final errorData = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  "Failed to add block: ${errorData['error'] ?? response.statusCode}")),
        );
      }
    } catch (e) {
      debugPrint("Add Block Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error adding block")),
      );
    }
  }

  Future<void> _addLot() async {
    if (_selectedBlockIdForLot.isEmpty || _lotNumberController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Please select a block and enter lot number")),
      );
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.post(
        Uri.parse('${AppConfig.apiUrl}/lots/add'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          "blockId": _selectedBlockIdForLot,
          "lotNumber": _lotNumberController.text,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        _lotNumberController.clear();
        _selectedBlockIdForLot = "";
        _selectedBlockForLot = "";
        await _fetchBlocksAndLots();

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Lot added successfully!"),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        final errorData = json.decode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  "Failed to add lot: ${errorData['error'] ?? response.statusCode}")),
        );
      }
    } catch (e) {
      debugPrint("Add Lot Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Error adding lot")),
      );
    }
  }

  Future<void> _deleteBlock(String id, String name) async {
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("DELETE BLOCK",
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text(
                "Are you sure you want to delete block '$name' and all its lots?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child:
                    const Text("CANCEL", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child:
                    const Text("DELETE", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.delete(
        Uri.parse('${AppConfig.apiUrl}/blocks/delete/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        await _fetchBlocksAndLots();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Block '$name' deleted successfully")),
        );
      }
    } catch (e) {
      debugPrint("Delete Block Error: $e");
    }
  }

  Future<void> _deleteLot(String id, String lotNumber) async {
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("DELETE LOT",
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text("Are you sure you want to delete lot '$lotNumber'?"),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child:
                    const Text("CANCEL", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                onPressed: () => Navigator.pop(context, true),
                child:
                    const Text("DELETE", style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.delete(
        Uri.parse('${AppConfig.apiUrl}/lots/delete/$id'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        await _fetchBlocksAndLots();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Lot '$lotNumber' deleted successfully")),
        );
      }
    } catch (e) {
      debugPrint("Delete Lot Error: $e");
    }
  }

  // Save all settings
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await _saveWaterRateWithHistory();
    await prefs.setString('monthly_dues', _monthlyDuesController.text);
    await prefs.setString('penalty_amount', _penaltyAmountController.text);
    await prefs.setString('penalty_days', _penaltyDaysController.text);

    // Save monthly dues to backend
    await _saveMonthlyDuesToBackend();

    // Save penalty settings to backend
    await _savePenaltySettingsToBackend();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("All Settings Published Successfully!"),
          backgroundColor: Color(0xFF176F63),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _visionController.dispose();
    _waterRateController.dispose();
    _monthlyDuesController.dispose();
    _penaltyAmountController.dispose();
    _penaltyDaysController.dispose();
    _facilityNameController.dispose();
    _facilityPriceController.dispose();
    _facilityCapacityController.dispose();
    _blockNameController.dispose();
    _lotNumberController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Row(
        children: [
          const SideNav(activeRoute: '/settings'),
          Expanded(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _buildHeroSection(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              vertical: 60, horizontal: 20),
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildWebSectionHeader("COMMUNITY BILLING RATES"),
                              const SizedBox(height: 10),
                              const Text(
                                "These values will automatically calculate totals in the Payments module.",
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                              const SizedBox(height: 25),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Water Rate (per m³)",
                                      _waterRateController,
                                      Icons.water_drop_outlined,
                                      prefixText: "₱ ",
                                    ),
                                  ),
                                  const SizedBox(width: 30),
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Fixed Monthly Dues",
                                      _monthlyDuesController,
                                      Icons.home_work_outlined,
                                      prefixText: "₱ ",
                                    ),
                                  ),
                                ],
                              ),
                              if (_waterRateHistory.isNotEmpty) ...[
                                const SizedBox(height: 20),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(8),
                                    border:
                                        Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(Icons.history,
                                              size: 18,
                                              color: Color(0xFF176F63)),
                                          SizedBox(width: 8),
                                          Text("RATE CHANGE HISTORY",
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                  color: Color(0xFF176F63))),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      ListView.builder(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: _waterRateHistory.length,
                                        itemBuilder: (context, index) {
                                          final history =
                                              _waterRateHistory[index];
                                          final date =
                                              DateTime.parse(history['date']);
                                          return Padding(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 4),
                                            child: InkWell(
                                              onTap: () => _applyHistoricalRate(
                                                  history['rate'].toDouble()),
                                              child: Row(
                                                children: [
                                                  Container(
                                                      width: 4,
                                                      height: 4,
                                                      decoration:
                                                          const BoxDecoration(
                                                              color: Color(
                                                                  0xFF176F63),
                                                              shape: BoxShape
                                                                  .circle)),
                                                  const SizedBox(width: 8),
                                                  Expanded(
                                                      child: Text(
                                                          "₱ ${history['rate']} - ${date.toString().split(' ')[0]}",
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      11))),
                                                  const Icon(Icons.history,
                                                      size: 16,
                                                      color: Color(0xFF176F63)),
                                                ],
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 30),
                              const Divider(),
                              const SizedBox(height: 30),
                              _buildWebSectionHeader("LATE PAYMENT PENALTY"),
                              const SizedBox(height: 10),
                              const Text(
                                "Configure fixed penalty for late monthly dues payments.",
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                              const SizedBox(height: 25),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Penalty Amount (₱)",
                                      _penaltyAmountController,
                                      Icons.money_off_outlined,
                                      prefixText: "₱ ",
                                    ),
                                  ),
                                  const SizedBox(width: 30),
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Days After Due Date",
                                      _penaltyDaysController,
                                      Icons.calendar_today_outlined,
                                      suffixText: "days",
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                margin: const EdgeInsets.only(top: 12),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.orange.shade200),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline,
                                        size: 18, color: Colors.orange),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "Example: ₱50 penalty will be added if payment is not received within 25 days after the due date.",
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.orange.shade800),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 30),
                              const Divider(),
                              const SizedBox(height: 30),
                              _buildWebSectionHeader("FACILITIES MANAGEMENT"),
                              const SizedBox(height: 10),
                              const Text(
                                "Add, edit, and manage bookable facilities for residents.",
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                              const SizedBox(height: 25),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: _showAddFacilityDialog,
                                      icon: const Icon(Icons.add_business),
                                      label: const Text("ADD NEW FACILITY"),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF176F63),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _fetchFacilities,
                                      icon: const Icon(Icons.refresh),
                                      label: const Text("REFRESH LIST"),
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(
                                            color: Color(0xFF176F63)),
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 14),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10)),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              if (_isLoadingFacilities)
                                const Center(child: CircularProgressIndicator())
                              else if (_facilities.isEmpty)
                                Container(
                                  padding: const EdgeInsets.all(40),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: BorderRadius.circular(12),
                                    border:
                                        Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: const Center(
                                    child: Column(
                                      children: [
                                        Icon(Icons.storefront,
                                            size: 50, color: Colors.grey),
                                        SizedBox(height: 10),
                                        Text("No facilities added yet",
                                            style:
                                                TextStyle(color: Colors.grey)),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _facilities.length,
                                  itemBuilder: (context, index) {
                                    final facility = _facilities[index];
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                            color: Colors.grey.shade200),
                                        boxShadow: [
                                          BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.03),
                                              blurRadius: 5,
                                              offset: const Offset(0, 2)),
                                        ],
                                      ),
                                      child: ListTile(
                                        leading: CircleAvatar(
                                          backgroundColor:
                                              const Color(0xFF176F63)
                                                  .withOpacity(0.1),
                                          child: Icon(
                                            facility['name']
                                                    .toString()
                                                    .toLowerCase()
                                                    .contains('court')
                                                ? Icons.sports_basketball
                                                : Icons.storefront,
                                            color: const Color(0xFF176F63),
                                          ),
                                        ),
                                        title: Text(
                                            facility['name']
                                                .toString()
                                                .toUpperCase(),
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold)),
                                        subtitle: Text(
                                          "₱ ${facility['price']} / hour | Capacity: ${facility['capacity'] ?? 0} pax",
                                          style: TextStyle(
                                              color: Colors.grey.shade600,
                                              fontSize: 12),
                                        ),
                                        trailing: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              icon: const Icon(Icons.camera_alt,
                                                  color: Colors.blue),
                                              onPressed: () =>
                                                  _uploadFacilityImage(
                                                      facility['_id']),
                                              tooltip: "Upload Image",
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.edit,
                                                  color: Colors.orange),
                                              onPressed: () => _updateFacility(
                                                  facility['_id'],
                                                  facility['price'].toString(),
                                                  facility['capacity']
                                                          ?.toString() ??
                                                      "0"),
                                              tooltip: "Edit",
                                            ),
                                            IconButton(
                                              icon: const Icon(Icons.delete,
                                                  color: Colors.red),
                                              onPressed: () => _deleteFacility(
                                                  facility['_id'],
                                                  facility['name']),
                                              tooltip: "Delete",
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              const SizedBox(height: 30),
                              const Divider(),
                              const SizedBox(height: 30),
                              Card(
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side: BorderSide(
                                        color: Colors.grey.shade200)),
                                child: Theme(
                                  data: Theme.of(context).copyWith(
                                      dividerColor: Colors.transparent),
                                  child: ExpansionTile(
                                    initiallyExpanded: _isBlockLotExpanded,
                                    onExpansionChanged: (expanded) {
                                      setState(() {
                                        _isBlockLotExpanded = expanded;
                                        if (expanded &&
                                            _blocksAndLots.isEmpty) {
                                          _fetchBlocksAndLots();
                                        }
                                      });
                                    },
                                    title: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text("BLOCK AND LOT MANAGEMENT",
                                            style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: Colors.black,
                                                letterSpacing: 2)),
                                        const SizedBox(height: 4),
                                        Text(
                                            "Manage subdivision blocks and lots",
                                            style: TextStyle(
                                                color: Colors.grey.shade600,
                                                fontSize: 12)),
                                      ],
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(16),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade50,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                border: Border.all(
                                                    color:
                                                        Colors.grey.shade200),
                                              ),
                                              child: Column(
                                                children: [
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child: TextField(
                                                          controller:
                                                              _blockNameController,
                                                          decoration:
                                                              const InputDecoration(
                                                            labelText:
                                                                "Block Name",
                                                            hintText:
                                                                "e.g., Block 1, Block A",
                                                            border:
                                                                OutlineInputBorder(),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 16),
                                                      ElevatedButton.icon(
                                                        onPressed: _addBlock,
                                                        icon: const Icon(
                                                            Icons.add),
                                                        label: const Text(
                                                            "ADD BLOCK"),
                                                        style: ElevatedButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              const Color(
                                                                  0xFF176F63),
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      20,
                                                                  vertical: 16),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 16),
                                                  Row(
                                                    children: [
                                                      Expanded(
                                                        child:
                                                            DropdownButtonFormField<
                                                                String>(
                                                          value: _selectedBlockForLot
                                                                  .isEmpty
                                                              ? null
                                                              : _selectedBlockForLot,
                                                          decoration:
                                                              const InputDecoration(
                                                            labelText:
                                                                "Select Block",
                                                            border:
                                                                OutlineInputBorder(),
                                                          ),
                                                          items: _blocksAndLots.map<
                                                                  DropdownMenuItem<
                                                                      String>>(
                                                              (block) {
                                                            return DropdownMenuItem<
                                                                String>(
                                                              value:
                                                                  block['name'],
                                                              child: Text(block[
                                                                  'name']),
                                                            );
                                                          }).toList(),
                                                          onChanged: (value) {
                                                            final selectedBlock =
                                                                _blocksAndLots
                                                                    .firstWhere(
                                                              (b) =>
                                                                  b['name'] ==
                                                                  value,
                                                              orElse: () =>
                                                                  null,
                                                            );
                                                            setState(() {
                                                              _selectedBlockForLot =
                                                                  value ?? "";
                                                              _selectedBlockIdForLot =
                                                                  selectedBlock !=
                                                                          null
                                                                      ? selectedBlock[
                                                                          '_id']
                                                                      : "";
                                                            });
                                                          },
                                                        ),
                                                      ),
                                                      const SizedBox(width: 16),
                                                      Expanded(
                                                        child: TextField(
                                                          controller:
                                                              _lotNumberController,
                                                          decoration:
                                                              const InputDecoration(
                                                            labelText:
                                                                "Lot Number",
                                                            hintText:
                                                                "e.g., 001, A-12",
                                                            border:
                                                                OutlineInputBorder(),
                                                          ),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 16),
                                                      ElevatedButton.icon(
                                                        onPressed: _addLot,
                                                        icon: const Icon(
                                                            Icons.add_home),
                                                        label: const Text(
                                                            "ADD LOT"),
                                                        style: ElevatedButton
                                                            .styleFrom(
                                                          backgroundColor:
                                                              const Color(
                                                                  0xFF176F63),
                                                          padding:
                                                              const EdgeInsets
                                                                  .symmetric(
                                                                  horizontal:
                                                                      20,
                                                                  vertical: 16),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            if (_isLoadingBlocks)
                                              const Center(
                                                  child:
                                                      CircularProgressIndicator())
                                            else if (_blocksAndLots.isEmpty)
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(40),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade50,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                      color:
                                                          Colors.grey.shade200),
                                                ),
                                                child: const Center(
                                                  child: Column(
                                                    children: [
                                                      Icon(Icons.location_city,
                                                          size: 50,
                                                          color: Colors.grey),
                                                      SizedBox(height: 10),
                                                      Text(
                                                          "No blocks added yet",
                                                          style: TextStyle(
                                                              color:
                                                                  Colors.grey)),
                                                    ],
                                                  ),
                                                ),
                                              )
                                            else
                                              ..._blocksAndLots
                                                  .asMap()
                                                  .entries
                                                  .map((entry) {
                                                final block = entry.value;
                                                final lots =
                                                    block['lots'] ?? [];
                                                final isExpanded =
                                                    _expandedBlocks
                                                        .contains(block['_id']);
                                                return Card(
                                                  margin: const EdgeInsets.only(
                                                      bottom: 8),
                                                  elevation: 0,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    side: BorderSide(
                                                        color: Colors
                                                            .grey.shade200),
                                                  ),
                                                  child: Column(
                                                    children: [
                                                      ListTile(
                                                        leading: Icon(
                                                            Icons.location_city,
                                                            color: const Color(
                                                                0xFF176F63)),
                                                        title: Text(
                                                            block['name'],
                                                            style: const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .bold)),
                                                        trailing: Row(
                                                          mainAxisSize:
                                                              MainAxisSize.min,
                                                          children: [
                                                            Text(
                                                                "${lots.length} lots",
                                                                style: TextStyle(
                                                                    color: Colors
                                                                        .grey
                                                                        .shade600,
                                                                    fontSize:
                                                                        12)),
                                                            IconButton(
                                                              icon: Icon(
                                                                  isExpanded
                                                                      ? Icons
                                                                          .expand_less
                                                                      : Icons
                                                                          .expand_more,
                                                                  color: Colors
                                                                      .grey
                                                                      .shade600),
                                                              onPressed: () {
                                                                setState(() {
                                                                  if (isExpanded) {
                                                                    _expandedBlocks
                                                                        .remove(
                                                                            block['_id']);
                                                                  } else {
                                                                    _expandedBlocks
                                                                        .add(block[
                                                                            '_id']);
                                                                  }
                                                                });
                                                              },
                                                            ),
                                                            IconButton(
                                                              icon: const Icon(
                                                                  Icons
                                                                      .delete_outline,
                                                                  color: Colors
                                                                      .red),
                                                              onPressed: () =>
                                                                  _deleteBlock(
                                                                      block[
                                                                          '_id'],
                                                                      block[
                                                                          'name']),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      if (isExpanded &&
                                                          lots.isNotEmpty)
                                                        Padding(
                                                          padding:
                                                              const EdgeInsets
                                                                  .fromLTRB(16,
                                                                  0, 16, 16),
                                                          child: Wrap(
                                                            spacing: 8,
                                                            runSpacing: 8,
                                                            children: List<
                                                                Widget>.from(
                                                              lots.map((lot) {
                                                                return Chip(
                                                                  label: Text(
                                                                      "Lot ${lot['lotNumber']}"),
                                                                  deleteIcon:
                                                                      const Icon(
                                                                          Icons
                                                                              .close,
                                                                          size:
                                                                              16),
                                                                  onDeleted: () =>
                                                                      _deleteLot(
                                                                          lot['_id'],
                                                                          lot['lotNumber']),
                                                                  backgroundColor:
                                                                      Colors
                                                                          .grey
                                                                          .shade100,
                                                                );
                                                              }).toList(),
                                                            ),
                                                          ),
                                                        ),
                                                      if (isExpanded &&
                                                          lots.isEmpty)
                                                        const Padding(
                                                          padding:
                                                              EdgeInsets.all(
                                                                  16),
                                                          child: Text(
                                                              "No lots in this block",
                                                              style: TextStyle(
                                                                  color: Colors
                                                                      .grey)),
                                                        ),
                                                    ],
                                                  ),
                                                );
                                              }),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 50),
                              const Divider(),
                              const SizedBox(height: 50),
                              _buildWebSectionHeader("SYSTEM MISSION & VISION"),
                              const SizedBox(height: 20),
                              _buildWebTextArea(
                                  "Mission Statement", _visionController),
                              const SizedBox(height: 50),
                              const Divider(),
                              const SizedBox(height: 50),
                              _buildWebSectionHeader(
                                  "CONTACT & SUPPORT IDENTITY"),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildWebInputField(
                                        "Primary Contact Person",
                                        _adminNameController,
                                        Icons.person_outline),
                                  ),
                                  const SizedBox(width: 30),
                                  Expanded(
                                    child: _buildWebInputField(
                                        "Support Email",
                                        _adminEmailController,
                                        Icons.mail_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 80),
                              Center(
                                child: Column(
                                  children: [
                                    ElevatedButton(
                                      onPressed: _saveSettings,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            const Color(0xFF176F63),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 80, vertical: 25),
                                        shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(5)),
                                        elevation: 0,
                                      ),
                                      child: const Text("PUBLISH CHANGES",
                                          style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              letterSpacing: 2)),
                                    ),
                                    const SizedBox(height: 20),
                                    const Text("Last updated: April 2026",
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 12)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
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

  void _showRateChangeConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Rate Change Confirmation"),
        content: Text(
            "Current rate: ₱${_waterRateController.text}\nNew rate will be saved to history.\n\nDo you want to proceed?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _saveWaterRateWithHistory();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                    content: Text("Rate change recorded in history!"),
                    backgroundColor: Color(0xFF176F63)),
              );
            },
            child: const Text("CONFIRM"),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 25),
      decoration: BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("ADMIN PORTAL",
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                  fontSize: 12)),
          Text("SYSTEM SETTINGS",
              style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  color: Color(0xFF176F63))),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80),
      color: const Color(0xFF176F63),
      child: Column(
        children: [
          const Text("PREFERENCES",
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 8)),
          const SizedBox(height: 10),
          Container(height: 4, width: 60, color: Colors.white),
          const SizedBox(height: 20),
          Text(
            "Configure billing rates, penalties, facilities, and subdivision layout.",
            style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 16,
                letterSpacing: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _buildWebSectionHeader(String title) {
    return Text(title,
        style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Colors.black,
            letterSpacing: 2));
  }

  Widget _buildWebInputField(
    String label,
    TextEditingController controller,
    IconData icon, {
    String? prefixText,
    String? suffixText,
    Function(String)? onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          onChanged: onChanged,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: Colors.black54),
            prefixText: prefixText,
            suffixText: suffixText,
            prefixStyle: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.black),
            suffixStyle: const TextStyle(
                fontWeight: FontWeight.bold, color: Colors.grey),
            enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.black12)),
            focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: Color(0xFF176F63), width: 2)),
          ),
        ),
      ],
    );
  }

  Widget _buildWebTextArea(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: "Enter mission statement...",
            fillColor: const Color(0xFFFBFBFB),
            filled: true,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(4),
                borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }
}
