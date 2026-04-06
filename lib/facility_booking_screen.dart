import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'sidebar.dart';
import 'bookings_list_screen.dart';
import 'add_facility.dart';
import 'config.dart';

class FacilityBookingScreen extends StatefulWidget {
  const FacilityBookingScreen({super.key});

  @override
  State<FacilityBookingScreen> createState() => _FacilityBookingScreenState();
}

class _FacilityBookingScreenState extends State<FacilityBookingScreen> {
  List<dynamic> _extraFacilities = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchExtraFacilities();
  }

  // --- 1. FETCH ALL FACILITIES FROM BACKEND ---
  Future<void> _fetchExtraFacilities() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http
          .get(
            Uri.parse('${AppConfig.apiUrl}/facilities/all'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        setState(() {
          _extraFacilities = json.decode(response.body);
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Fetch Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. DELETE FACILITY LOGIC ---
  Future<void> _deleteFacility(String id, String name) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("DELETE FACILITY"),
            content: Text(
              "Are you sure you want to delete '$name' permanently?",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("CANCEL"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text(
                  "DELETE",
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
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
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("$name deleted successfully")));
        _fetchExtraFacilities(); // Refresh the list
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error: Could not delete facility")),
        );
      }
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/facility_booking'),
          Expanded(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.black, width: 1.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildControlsRow(context),
                          Expanded(
                            child: _isLoading
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Color(0xFF176F63),
                                    ),
                                  )
                                : Padding(
                                    padding: const EdgeInsets.all(24.0),
                                    child: _extraFacilities.isEmpty
                                        ? const Center(
                                            child: Text(
                                              "NO FACILITIES ADDED YET",
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          )
                                        : GridView.builder(
                                            gridDelegate:
                                                const SliverGridDelegateWithFixedCrossAxisCount(
                                                  crossAxisCount: 3,
                                                  crossAxisSpacing: 24,
                                                  mainAxisSpacing: 24,
                                                  childAspectRatio: 0.85,
                                                ),
                                            itemCount: _extraFacilities.length,
                                            itemBuilder: (context, index) {
                                              final f = _extraFacilities[index];
                                              final name =
                                                  f['name']
                                                      ?.toString()
                                                      .toUpperCase() ??
                                                  "N/A";

                                              // Dynamic Colors/Icons based on name
                                              Color cardColor =
                                                  Colors.blue.shade200;
                                              IconData cardIcon =
                                                  Icons.add_business;

                                              if (name.contains("COURT")) {
                                                cardColor =
                                                    Colors.orange.shade200;
                                                cardIcon =
                                                    Icons.sports_basketball;
                                              } else if (name.contains(
                                                "CLUBHOUSE",
                                              )) {
                                                cardColor =
                                                    Colors.green.shade200;
                                                cardIcon = Icons.house;
                                              }

                                              return _buildFacilityCard(
                                                id: f['_id'],
                                                imageColor: cardColor,
                                                imageIcon: cardIcon,
                                                name: name,
                                                rate:
                                                    "₱ ${f['price'] ?? '0'}.00",
                                                capacity:
                                                    "${f['capacity'] ?? '0'} PAX",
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

  // ================= UI HELPERS =================

  Widget _buildControlsRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(10),
          topRight: Radius.circular(10),
        ),
        border: Border(bottom: BorderSide(color: Colors.black, width: 1.5)),
      ),
      child: Row(
        children: [
          const Text("SEARCH: ", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          SizedBox(
            width: 300,
            height: 40,
            child: TextField(
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[300],
                hintText: "SEARCH",
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          _buildTabButton("FACILITIES", isActive: true),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const BookingsListScreen(),
              ),
            ),
            child: _buildTabButton("BOOKINGS", isActive: false),
          ),
          const Spacer(),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await showDialog(
                context: context,
                builder: (context) => const AddFacilityDialog(),
              );
              if (result == true) _fetchExtraFacilities();
            },
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: const Text("ADD NEW FACILITY"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black,
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFacilityCard({
    required String id,
    required Color imageColor,
    required IconData imageIcon,
    required String name,
    required String rate,
    required String capacity,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF176F63),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.black, width: 1.5),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 4,
            child: Stack(
              children: [
                Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: imageColor,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: Colors.black54),
                  ),
                  child: Center(
                    child: Icon(imageIcon, size: 50, color: Colors.black45),
                  ),
                ),
                Positioned(
                  top: 5,
                  right: 5,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 18,
                    child: IconButton(
                      icon: const Icon(
                        Icons.delete_forever,
                        color: Colors.red,
                        size: 20,
                      ),
                      onPressed: () => _deleteFacility(id, name),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoText("NAME:", name),
                      const SizedBox(height: 4),
                      _buildInfoText("RATE / HR:", rate),
                      const SizedBox(height: 4),
                      _buildInfoText("CAPACITY:", capacity),
                    ],
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 35,
                    child: ElevatedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              BookingsListScreen(selectedFacility: name),
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text(
                        "VIEW BOOKINGS",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoText(String label, String value) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(color: Colors.black, fontSize: 12),
        children: [
          TextSpan(
            text: "$label ",
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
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
              Icon(Icons.event_available, size: 38),
              SizedBox(width: 12),
              Text(
                "FACILITY BOOKING",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const Icon(Icons.account_circle_outlined, size: 35),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label, {required bool isActive}) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.grey[600],
          fontWeight: FontWeight.w900,
          fontSize: 14,
        ),
      ),
    );
  }
}
