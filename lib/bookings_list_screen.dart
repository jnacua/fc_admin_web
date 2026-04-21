import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'sidebar.dart';
import 'facility_booking_screen.dart';
import 'add_facility.dart';
import 'config.dart';

class BookingsListScreen extends StatefulWidget {
  final String? selectedFacility;
  const BookingsListScreen({super.key, this.selectedFacility});

  @override
  State<BookingsListScreen> createState() => _BookingsListScreenState();
}

class _BookingsListScreenState extends State<BookingsListScreen> {
  List<dynamic> _bookings = [];
  List<dynamic> _filteredBookings = []; // ✅ Added for Search
  bool _isLoading = true;
  final TextEditingController _searchController =
      TextEditingController(); // ✅ Added Controller

  @override
  void initState() {
    super.initState();
    _fetchBookings();
    _searchController.addListener(_filterSearch); // ✅ Listen for search changes
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ✅ New Filter Logic
  void _filterSearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredBookings = _bookings.where((b) {
        final name = (b['userName'] ?? "").toString().toLowerCase();
        return name.contains(query);
      }).toList();
    });
  }

  // --- 1. FETCH BOOKINGS ---
  Future<void> _fetchBookings() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http
          .get(
            Uri.parse('${AppConfig.apiUrl}/facilities/bookings'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        List<dynamic> data = json.decode(response.body);
        if (!mounted) return;
        setState(() {
          if (widget.selectedFacility != null) {
            _bookings = data
                .where(
                  (b) =>
                      b['facilityName'].toString().toUpperCase() ==
                      widget.selectedFacility!.toUpperCase(),
                )
                .toList();
          } else {
            _bookings = data;
          }
          _filteredBookings = List.from(_bookings); // Initialize filtered list
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Fetch Error: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. UPDATE STATUS ---
  Future<void> _updateStatus(String bookingId, String newStatus) async {
    String? reason;

    // ✅ Redesigned UI Dialog for Reason
    if (newStatus.toUpperCase() == "REJECTED" ||
        newStatus.toUpperCase() == "CANCELLED") {
      reason = await _showReasonDialog(newStatus);
      if (reason == null) return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');
      final String standardizedStatus = newStatus.toUpperCase();

      final response = await http.patch(
        Uri.parse('${AppConfig.apiUrl}/facilities/review/$bookingId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'status': standardizedStatus,
          'reason': reason ?? "",
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Booking marked as $standardizedStatus"),
            backgroundColor: const Color(0xFF176F63),
          ),
        );
        await _fetchBookings();
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  // ✅ BEAUTIFIED REASON DIALOG
  Future<String?> _showReasonDialog(String action) async {
    TextEditingController reasonController = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 400,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.red.shade50,
                    child: Icon(Icons.info_outline, color: Colors.red.shade700),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    "REASON FOR ${action.toUpperCase()}",
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                "Please specify why this reservation is being declined. This message will be sent to the resident.",
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: reasonController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: "e.g., Facility is under maintenance...",
                  hintStyle: const TextStyle(fontSize: 13),
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      "CANCEL",
                      style: TextStyle(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade700,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    onPressed: () {
                      if (reasonController.text.trim().isEmpty) return;
                      Navigator.pop(context, reasonController.text);
                    },
                    child: const Text(
                      "CONFIRM",
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- 3. DELETE BOOKING ---
  Future<void> _deleteBooking(String bookingId) async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("CONFIRM DELETE"),
            content: const Text(
              "Are you sure you want to remove this booking?",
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
                  style: TextStyle(color: Colors.red),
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
        Uri.parse('${AppConfig.apiUrl}/facilities/bookings/$bookingId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        // ✅ CRITICAL: Refresh the list
        await _fetchBookings();
      }
    } catch (e) {
      debugPrint("Delete Error: $e");
    }
  }

  // --- 4. SHOW PROOF DIALOG (CLOUDINARY READY) ---
  void _showProofDialog(String? proofPath) {
    String displayUrl = "";

    if (proofPath != null && proofPath.isNotEmpty) {
      if (proofPath.startsWith('http')) {
        displayUrl = proofPath; // Full Cloudinary URL
      } else {
        String cleanPath = proofPath.startsWith('/')
            ? proofPath.substring(1)
            : proofPath;
        String baseUrl = AppConfig.apiUrl.replaceAll('/api', '');
        displayUrl = '$baseUrl/$cleanPath';
      }
    }

    debugPrint("📸 FACILITY PROOF URL: $displayUrl");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          "PROOF OF PAYMENT",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 400,
          height: 500,
          child: displayUrl.isNotEmpty
              ? Image.network(
                  displayUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator());
                  },
                  errorBuilder: (context, error, stackTrace) {
                    debugPrint("❌ Image Load Failed: $error");
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.broken_image,
                            size: 50,
                            color: Colors.grey,
                          ),
                          SizedBox(height: 10),
                          Text(
                            "COULD NOT LOAD IMAGE",
                            style: TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  },
                )
              : const Center(child: Text("NO PROOF UPLOADED")),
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
                                      onRefresh:
                                          _fetchBookings, // ✅ Swipe refresh
                                      child: _filteredBookings.isEmpty
                                          ? const Center(
                                              child: Text(
                                                "NO BOOKINGS FOUND",
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            )
                                          : ListView.builder(
                                              padding: const EdgeInsets.all(8),
                                              itemCount:
                                                  _filteredBookings.length,
                                              itemBuilder: (context, index) {
                                                final b =
                                                    _filteredBookings[index];
                                                return _buildBookingRow(
                                                  id: b['_id'],
                                                  name:
                                                      (b['userName'] ?? "User")
                                                          .toString()
                                                          .toUpperCase(),
                                                  facility:
                                                      (b['facilityName'] ??
                                                              "N/A")
                                                          .toString()
                                                          .toUpperCase(),
                                                  datetime:
                                                      "${b['bookingDate'].toString().split('T')[0]}\n${b['timeSlot'] ?? ''}",
                                                  status: b['status']
                                                      .toString()
                                                      .toUpperCase(),
                                                  proofPath:
                                                      b['proofOfPayment'],
                                                );
                                              },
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
                "BOOKINGS LIST",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          const Icon(Icons.account_circle_outlined, size: 35),
        ],
      ),
    );
  }

  Widget _buildControlsRow(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          const Text("SEARCH: ", style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),
          SizedBox(
            width: 200,
            height: 35,
            child: TextField(
              controller: _searchController, // ✅ Attached Controller
              decoration: InputDecoration(
                hintText: "By Name",
                filled: true,
                fillColor: Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          GestureDetector(
            onTap: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const FacilityBookingScreen(),
              ),
            ),
            child: _buildTabButton("FACILITIES", isActive: false),
          ),
          const SizedBox(width: 10),
          _buildTabButton("BOOKINGS", isActive: true),
          const Spacer(),
          if (widget.selectedFacility != null)
            Text(
              "FILTER: ${widget.selectedFacility}",
              style: const TextStyle(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
        ],
      ),
    );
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
            flex: 3,
            child: Text(
              "NAME",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "FACILITY",
              style: TextStyle(fontWeight: FontWeight.w900),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              "DATE AND TIME",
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
            flex: 4,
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

  Widget _buildBookingRow({
    required String id,
    required String name,
    required String facility,
    required String datetime,
    required String status,
    String? proofPath,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              facility,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              datetime,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11,
                color: status == "APPROVED"
                    ? Colors.green
                    : (status == "REJECTED" || status == "CANCELLED"
                          ? Colors.red
                          : Colors.orange),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 4,
              runSpacing: 4,
              children: [
                _buildActionBtn(
                  "VIEW PROOF",
                  () => _showProofDialog(proofPath),
                  color: Colors.blue,
                ),
                if (status == "PENDING") ...[
                  _buildActionBtn(
                    "APPROVE",
                    () => _updateStatus(id, "Approved"),
                  ),
                  _buildActionBtn(
                    "REJECT",
                    () => _updateStatus(id, "Rejected"),
                    color: Colors.red,
                  ),
                ] else if (status == "APPROVED") ...[
                  _buildActionBtn(
                    "CANCEL",
                    () => _updateStatus(id, "Cancelled"),
                    color: Colors.orange,
                  ),
                ],
                IconButton(
                  icon: const Icon(
                    Icons.delete_forever,
                    color: Colors.red,
                    size: 20,
                  ),
                  onPressed: () => _deleteBooking(id),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(
    String label,
    VoidCallback onTap, {
    Color color = const Color(0xFF176F63),
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, {required bool isActive}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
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
    );
  }
}
