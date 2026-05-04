import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart'; // ✅ Use file_picker instead of image_picker for web
import 'sidebar.dart';
import 'bookings_list_screen.dart';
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

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/facilities/all'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 15));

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
    bool confirm = await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            title: const Text("DELETE FACILITY",
                style: TextStyle(fontWeight: FontWeight.bold)),
            content: Text(
                "Are you sure you want to delete '$name' permanently? This action cannot be undone."),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text("CANCEL",
                      style: TextStyle(color: Colors.grey))),
              ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text("DELETE",
                      style: TextStyle(color: Colors.white))),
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
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("$name deleted successfully")));
        _fetchExtraFacilities();
      }
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  // --- 3. UPLOAD FACILITY IMAGE (Using File Picker for Web Compatibility) ---
  Future<void> _uploadFacilityImage(
      String facilityId, String facilityName) async {
    try {
      // Use file_picker instead of image_picker for web compatibility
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

      // Handle the file upload (works for both web and mobile)
      if (result.files.first.bytes != null) {
        // For Web (bytes)
        request.files.add(http.MultipartFile.fromBytes(
          'facilityImage',
          result.files.first.bytes!,
          filename: result.files.first.name,
        ));
      } else if (result.files.first.path != null) {
        // For Mobile/Desktop (path)
        request.files.add(await http.MultipartFile.fromPath(
          'facilityImage',
          result.files.first.path!,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Facility image uploaded successfully!")),
        );
        _fetchExtraFacilities();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Failed to upload image: ${response.statusCode}")),
        );
      }
    } catch (e) {
      debugPrint("Upload Image Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Error uploading image. Please try again.")),
      );
    }
  }

  // --- 4. VIEW FULL SCREEN IMAGE ---
  void _viewFullScreenImage(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.black87,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.broken_image,
                        size: 100,
                        color: Colors.white54),
                  ),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 32),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- 5. BEAUTIFIED EDIT FACILITY DIALOG ---
  Future<void> _showEditRateDialog(dynamic facility) async {
    final TextEditingController rateController =
        TextEditingController(text: facility['price'].toString());
    final TextEditingController capacityController =
        TextEditingController(text: facility['capacity'].toString());

    bool? updated = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 450,
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                      backgroundColor: Color(0xFF176F63),
                      child: Icon(Icons.edit, color: Colors.white)),
                  const SizedBox(width: 15),
                  Text("EDIT ${facility['name'].toString().toUpperCase()}",
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w900)),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                  "Update the pricing and capacity details for this facility.",
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
              const Divider(height: 40),
              _buildModernTextField(
                  "Rate per Hour (₱)", rateController, Icons.payments_outlined),
              const SizedBox(height: 20),
              _buildModernTextField(
                  "Capacity (PAX)", capacityController, Icons.people_outline),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("CANCEL",
                          style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold))),
                  const SizedBox(width: 15),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF176F63),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 30, vertical: 20),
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
                              '${AppConfig.apiUrl}/facilities/update/${facility['_id']}'),
                          headers: {
                            'Authorization': 'Bearer $token',
                            'Content-Type': 'application/json'
                          },
                          body: jsonEncode({
                            "price": double.tryParse(rateController.text) ??
                                facility['price'],
                            "capacity": int.tryParse(capacityController.text) ??
                                facility['capacity'],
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
      _fetchExtraFacilities();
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
                        color: Colors.white,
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
                                        color: Color(0xFF176F63)))
                                : Padding(
                                    padding: const EdgeInsets.all(24.0),
                                    child: _extraFacilities.isEmpty
                                        ? const Center(
                                            child: Text(
                                                "NO FACILITIES ADDED YET",
                                                style: TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold)))
                                        : GridView.builder(
                                            gridDelegate:
                                                const SliverGridDelegateWithFixedCrossAxisCount(
                                              crossAxisCount: 3,
                                              crossAxisSpacing: 24,
                                              mainAxisSpacing: 24,
                                              childAspectRatio: 0.75,
                                            ),
                                            itemCount: _extraFacilities.length,
                                            itemBuilder: (context, index) {
                                              final f = _extraFacilities[index];
                                              final name = f['name']
                                                      ?.toString()
                                                      .toUpperCase() ??
                                                  "N/A";

                                              Color cardColor =
                                                  Colors.blue.shade50;
                                              IconData cardIcon =
                                                  Icons.storefront;

                                              if (name.contains("COURT")) {
                                                cardColor =
                                                    Colors.orange.shade50;
                                                cardIcon =
                                                    Icons.sports_basketball;
                                              } else if (name
                                                  .contains("CLUBHOUSE")) {
                                                cardColor =
                                                    Colors.green.shade50;
                                                cardIcon =
                                                    Icons.holiday_village;
                                              }

                                              return _buildFacilityCard(
                                                facility: f,
                                                imageColor: cardColor,
                                                imageIcon: cardIcon,
                                                name: name,
                                                rate:
                                                    "₱ ${f['price'] ?? '0'}.00",
                                                capacity:
                                                    "${f['capacity'] ?? '0'} PAX",
                                                facilityImageUrl:
                                                    f['facilityImageUrl'],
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
            topLeft: Radius.circular(10), topRight: Radius.circular(10)),
        border: Border(bottom: BorderSide(color: Colors.black12, width: 1)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 300,
            height: 40,
            child: TextField(
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.grey[100],
                hintText: "Search facilities...",
                prefixIcon: const Icon(Icons.search, size: 20),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none),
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
                    builder: (context) => const BookingsListScreen())),
            child: _buildTabButton("BOOKINGS", isActive: false),
          ),
          const Spacer(),
          // Refresh Button
          IconButton(
            onPressed: _fetchExtraFacilities,
            icon: const Icon(Icons.refresh, color: Color(0xFF176F63)),
            tooltip: "Refresh",
          ),
        ],
      ),
    );
  }

  Widget _buildFacilityCard({
    required dynamic facility,
    required Color imageColor,
    required IconData imageIcon,
    required String name,
    required String rate,
    required String capacity,
    String? facilityImageUrl,
  }) {
    final String id = facility['_id'];
    final String imageUrl = facilityImageUrl ?? '';
    final bool hasImage = imageUrl.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Image Area
          Expanded(
            flex: 3,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: hasImage ? Colors.transparent : imageColor,
                    borderRadius:
                        const BorderRadius.vertical(top: Radius.circular(15)),
                  ),
                  child: hasImage
                      ? ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(15)),
                          child: InkWell(
                            onTap: () => _viewFullScreenImage(imageUrl),
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              errorBuilder: (context, error, stackTrace) =>
                                  Center(
                                child: Icon(imageIcon,
                                    size: 50, color: Colors.grey.shade400),
                              ),
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return Center(
                                  child: CircularProgressIndicator(
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                  ),
                                );
                              },
                            ),
                          ),
                        )
                      : Center(
                          child: Icon(imageIcon,
                              size: 50,
                              color: const Color(0xFF176F63).withOpacity(0.3)),
                        ),
                ),
                // Upload Image Button
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 18),
                      onPressed: () => _uploadFacilityImage(id, name),
                      tooltip: "Upload Facility Image",
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Info Area
          Expanded(
            flex: 7,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 8),
                  _cardInfoRow(Icons.payments_outlined, "Rate:", rate),
                  const SizedBox(height: 4),
                  _cardInfoRow(Icons.group_outlined, "Capacity:", capacity),
                  const Spacer(),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // VIEW BOOKINGS BUTTON
                      TextButton(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) =>
                                  BookingsListScreen(selectedFacility: name)),
                        ),
                        child: const Text("VIEW BOOKINGS",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF176F63),
                                fontSize: 10)),
                      ),
                      // ACTION ICONS
                      Row(
                        children: [
                          if (hasImage)
                            IconButton(
                              icon: const Icon(Icons.fullscreen,
                                  color: Colors.blue),
                              tooltip: "View full screen",
                              onPressed: () => _viewFullScreenImage(imageUrl),
                              iconSize: 18,
                            ),
                          IconButton(
                            icon:
                                const Icon(Icons.edit_note, color: Colors.blue),
                            tooltip: "Edit details",
                            onPressed: () => _showEditRateDialog(facility),
                            iconSize: 18,
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            tooltip: "Delete facility",
                            onPressed: () => _deleteFacility(id, name),
                            iconSize: 18,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey),
        const SizedBox(width: 6),
        Text("$label ",
            style: const TextStyle(
                color: Colors.grey, fontWeight: FontWeight.bold, fontSize: 11)),
        Text(value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
      ],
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
              Icon(Icons.villa_outlined, size: 38, color: Color(0xFF176F63)),
              SizedBox(width: 12),
              Text("FACILITY MANAGEMENT",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ],
          ),
          const CircleAvatar(
            backgroundColor: Color(0xFF176F63),
            child: Icon(Icons.person, color: Colors.white),
          ),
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
        color: isActive ? const Color(0xFF176F63) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: isActive ? null : Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.grey[600],
          fontWeight: FontWeight.w900,
          fontSize: 13,
        ),
      ),
    );
  }
}
