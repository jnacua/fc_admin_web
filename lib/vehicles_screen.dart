import 'package:flutter/material.dart';
import 'sidebar.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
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

  // ================= AUDIT LOGGING HELPER =================
  Future<void> _logAudit(String action, String entity, String details,
      {String? entityId, String? entityName}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      // Get current user info
      final userName = prefs.getString('user_name') ?? 'Admin User';
      final userRole = prefs.getString('user_role') ?? 'ADMIN';

      final response = await http.post(
        Uri.parse('${AppConfig.apiUrl}/audit/log'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'action': action,
          'entity': entity,
          'entityId': entityId,
          'entityName': entityName,
          'details': details,
          'userName': userName,
          'userRole': userRole,
        }),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint("✅ Audit logged: $action - $entity");
      } else {
        debugPrint(
            "⚠️ Audit log failed: ${response.statusCode} - ${response.body}");
      }
    } catch (e) {
      debugPrint("❌ Audit log error: $e");
    }
  }

  // --- HELPER: CLEAN IMAGE URL ---
  String getCleanImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return "";

    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }

    String cleanPath = rawPath.replaceAll('\\', '/');

    if (cleanPath.contains('/uploads/uploads/')) {
      cleanPath = cleanPath.replaceAll('/uploads/uploads/', '/uploads/');
    }

    cleanPath = cleanPath.replaceAll(RegExp(r'/{2,}'), '/');

    if (cleanPath.startsWith('/')) {
      cleanPath = cleanPath.substring(1);
    }

    final String base = AppConfig.apiUrl.replaceAll('/api', '');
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

        // Log view action
        await _logAudit(
          'VIEW',
          'VEHICLE',
          "Admin viewed all vehicles. Total: ${allVehicles.length} vehicles",
        );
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

      // Find the vehicle being updated
      final vehicle = allVehicles.firstWhere((v) => v['_id'] == id);
      final oldStatus = vehicle['status'];
      final licenseNumber = vehicle['licenseNumber'] ?? 'Unknown';
      final ownerName = vehicle['owner']?['name'] ?? 'Unknown';

      final response = await http.put(
        Uri.parse('${AppConfig.apiUrl}/vehicles/admin/approve/$id'),
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: jsonEncode({"status": newStatus}),
      );

      if (response.statusCode == 200) {
        // Log the status change with detailed information
        final String details = '''
Vehicle status changed:
  • License Number: $licenseNumber
  • Owner: $ownerName
  • Old Status: $oldStatus
  • New Status: $newStatus
''';

        await _logAudit(
          'UPDATE', // Using UPDATE action from schema
          'VEHICLE',
          details,
          entityId: id,
          entityName: licenseNumber,
        );

        fetchAdminVehicles();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Vehicle $newStatus successfully"),
              backgroundColor:
                  newStatus == "Approved" ? Colors.green : Colors.orange,
            ),
          );
        }
      } else {
        // Log failure
        await _logAudit(
          'UPDATE',
          'VEHICLE',
          "Failed to update vehicle status: ${response.statusCode} - ${response.body}",
          entityId: id,
          entityName: licenseNumber,
        );
      }
    } catch (e) {
      debugPrint("Update Error: $e");

      // Log error
      await _logAudit(
        'UPDATE',
        'VEHICLE',
        "Error updating vehicle status: $e",
        entityId: id,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Error updating vehicle status")),
        );
      }
    }
  }

  // ✅ HIGH QUALITY IMAGE PREVIEW WITH PHOTO VIEW
  void _showHighQualityImagePreview(String imageUrl, String title) {
    final cleanUrl = getCleanImageUrl(imageUrl);

    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.95),
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: Colors.transparent,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.transparent,
          child: Stack(
            children: [
              // Close button
              Positioned(
                top: 40,
                right: 20,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24),
                    ),
                    child:
                        const Icon(Icons.close, color: Colors.white, size: 28),
                  ),
                ),
              ),

              // Title
              Positioned(
                top: 40,
                left: 20,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              // High Quality Image with Zoom
              Center(
                child: PhotoView(
                  imageProvider: CachedNetworkImageProvider(
                    cleanUrl,
                    maxWidth: 2000, // Request high resolution
                    cacheKey: cleanUrl,
                  ),
                  minScale: PhotoViewComputedScale.contained,
                  maxScale: PhotoViewComputedScale.covered * 3,
                  initialScale: PhotoViewComputedScale.contained,
                  backgroundDecoration: const BoxDecoration(
                    color: Colors.transparent,
                  ),
                  loadingBuilder: (context, event) => Center(
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(color: Colors.white),
                          const SizedBox(height: 12),
                          Text(
                            'Loading high quality image...',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                          if (event != null)
                            Text(
                              '${((event.expectedTotalBytes != null && event.expectedTotalBytes! > 0) ? ((event.cumulativeBytesLoaded / event.expectedTotalBytes!) * 100).toStringAsFixed(0) : '0')}%',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 10),
                            ),
                        ],
                      ),
                    ),
                  ),
                  errorBuilder: (context, error, stackTrace) => Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.broken_image,
                            size: 80, color: Colors.white54),
                        const SizedBox(height: 16),
                        Text(
                          "Failed to load image",
                          style: TextStyle(color: Colors.white54, fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);
                            _showHighQualityImagePreview(imageUrl, title);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF176F63),
                          ),
                          child: const Text("Retry"),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Instructions
              Positioned(
                bottom: 30,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: Colors.white24),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.pinch, color: Colors.white70, size: 18),
                        SizedBox(width: 10),
                        Icon(Icons.zoom_in, color: Colors.white70, size: 18),
                        SizedBox(width: 10),
                        Text(
                          "Pinch to zoom • Double tap to reset",
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ DOCUMENT VIEWER WITH HD PREVIEW
  void _viewDocument(String title, String imageUrl) {
    final cleanUrl = getCleanImageUrl(imageUrl);

    // Log document view
    _logAudit(
      'VIEW',
      'VEHICLE',
      "Viewed $title document",
    );

    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(20),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF176F63),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      title == "OR/CR Document"
                          ? Icons.assignment_outlined
                          : Icons.directions_car_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.toUpperCase(),
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            title == "OR/CR Document"
                                ? "Official Receipt / Certificate of Registration"
                                : "Vehicle Photo",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close,
                            color: Colors.white, size: 24),
                      ),
                    ),
                  ],
                ),
              ),

              // Image Preview (HD Quality)
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _showHighQualityImagePreview(imageUrl, title);
                  },
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade300),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.shade200,
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CachedNetworkImage(
                        imageUrl: cleanUrl,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        memCacheWidth: 1200, // Cache higher resolution
                        memCacheHeight: 1200,
                        placeholder: (context, url) => Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const CircularProgressIndicator(
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFF176F63)),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                "Loading high quality image...",
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        errorWidget: (context, url, error) => Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.broken_image,
                                  size: 60, color: Colors.grey.shade400),
                              const SizedBox(height: 12),
                              Text(
                                "Failed to load image",
                                style: TextStyle(
                                    color: Colors.grey.shade600, fontSize: 14),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton(
                                onPressed: () {
                                  Navigator.pop(context);
                                  _viewDocument(title, imageUrl);
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF176F63),
                                ),
                                child: const Text("Retry"),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Action Buttons
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  border: Border(top: BorderSide(color: Colors.grey.shade200)),
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, size: 20),
                        label: const Text("CLOSE"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.grey.shade700,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _showHighQualityImagePreview(imageUrl, title);
                        },
                        icon: const Icon(Icons.fullscreen, size: 20),
                        label: const Text("FULL SCREEN"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF176F63),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ DOCUMENT SELECTION DIALOG
  void _showDocumentDialog(dynamic vehicle) {
    final proofImageUrl = vehicle['proofImagePath'];
    final carImageUrl = vehicle['carImagePath'];
    final ownerName = vehicle['owner'] != null
        ? vehicle['owner']['name'].toString().toUpperCase()
        : "UNKNOWN";
    final licenseNumber = vehicle['licenseNumber'] ?? "N/A";
    final vehicleType = vehicle['vehicleType'] ?? "N/A";
    final status = vehicle['status'] ?? "Pending";

    // Log document viewing
    _logAudit(
      'VIEW',
      'VEHICLE',
      "Viewed documents for vehicle: $licenseNumber (Owner: $ownerName)",
      entityId: vehicle['_id'],
      entityName: licenseNumber,
    );

    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Container(
          width: 500,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: Color(0xFF176F63),
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.description,
                          color: Colors.white, size: 28),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "VEHICLE DOCUMENTS",
                            style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 11,
                                letterSpacing: 1),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            licenseNumber,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: status == "Approved"
                            ? Colors.green
                            : (status == "Pending"
                                ? Colors.orange
                                : Colors.red),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ),

              // Vehicle Info
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  border:
                      Border(bottom: BorderSide(color: Colors.grey.shade200)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        children: [
                          Icon(Icons.person,
                              color: const Color(0xFF176F63), size: 20),
                          const SizedBox(height: 4),
                          Text("OWNER",
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey.shade600)),
                          Text(ownerName,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 11)),
                        ],
                      ),
                    ),
                    Container(
                        width: 1, height: 40, color: Colors.grey.shade300),
                    Expanded(
                      child: Column(
                        children: [
                          Icon(Icons.electric_car,
                              color: const Color(0xFF176F63), size: 20),
                          const SizedBox(height: 4),
                          Text("VEHICLE TYPE",
                              style: TextStyle(
                                  fontSize: 10, color: Colors.grey.shade600)),
                          Text(vehicleType,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Document Buttons with Preview Thumbnails
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // OR/CR Button with Preview
                    Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () =>
                            _viewDocument("OR/CR Document", proofImageUrl),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              // Thumbnail Preview
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: getCleanImageUrl(proofImageUrl),
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    width: 60,
                                    height: 60,
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.image,
                                        color: Colors.grey),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                    width: 60,
                                    height: 60,
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.broken_image,
                                        color: Colors.grey),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "PROOF OF OWNERSHIP",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF176F63),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "OR/CR Document",
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: Color(0xFF176F63)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Vehicle Photo Button with Preview
                    Material(
                      elevation: 2,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        onTap: () =>
                            _viewDocument("Vehicle Photo", carImageUrl),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              // Thumbnail Preview
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: CachedNetworkImage(
                                  imageUrl: getCleanImageUrl(carImageUrl),
                                  width: 60,
                                  height: 60,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => Container(
                                    width: 60,
                                    height: 60,
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.image,
                                        color: Colors.grey),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      Container(
                                    width: 60,
                                    height: 60,
                                    color: Colors.grey.shade200,
                                    child: const Icon(Icons.broken_image,
                                        color: Colors.grey),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      "VEHICLE PHOTO",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: Color(0xFF176F63),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      "Actual vehicle image",
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: Color(0xFF176F63)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Close Button
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.grey.shade700,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: BorderSide(color: Colors.grey.shade300),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("CLOSE"),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    if (status == "Approved") return Colors.green[700]!;
    if (status == "Pending") return Colors.orange[800]!;
    return Colors.red;
  }

  Widget _buildGreenBtn(String label, VoidCallback onTap,
      {bool isArchive = false}) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: isArchive ? Colors.red : const Color(0xFF176F63),
        minimumSize: const Size(80, 30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      child: Text(label,
          style: const TextStyle(
              fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
    );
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
                                        color: Color(0xFF176F63)))
                                : Container(
                                    color: Colors.grey[350],
                                    child: _filterVehiclesByTab().isEmpty
                                        ? const Center(
                                            child: Text(
                                                "No vehicles found in this category."))
                                        : ListView.builder(
                                            padding: const EdgeInsets.all(8),
                                            itemCount:
                                                _filterVehiclesByTab().length,
                                            itemBuilder: (context, index) {
                                              return Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 8.0),
                                                child: _buildTableRow(
                                                    _filterVehiclesByTab()[
                                                        index]),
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
            bottom: BorderSide(color: Colors.black, width: 1.5)),
      ),
      child: Row(
        children: const [
          Expanded(
              flex: 2,
              child: Text("OWNER",
                  style: TextStyle(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center)),
          Expanded(
              flex: 2,
              child: Text("LICENSE PLATE #",
                  style: TextStyle(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center)),
          Expanded(
              flex: 2,
              child: Text("VEHICLE TYPE",
                  style: TextStyle(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center)),
          Expanded(
              flex: 2,
              child: Text("DOCUMENTS",
                  style: TextStyle(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center)),
          Expanded(
              flex: 2,
              child: Text("STATUS",
                  style: TextStyle(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center)),
          Expanded(
              flex: 2,
              child: Text("ACTIONS",
                  style: TextStyle(fontWeight: FontWeight.w900),
                  textAlign: TextAlign.center)),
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
          borderRadius: BorderRadius.circular(4)),
      child: Row(
        children: [
          Expanded(
              flex: 2,
              child: Text(ownerName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text(vehicle['licenseNumber'] ?? "N/A",
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(
              flex: 2,
              child: Text(vehicle['vehicleType'] ?? "N/A",
                  textAlign: TextAlign.center)),
          Expanded(
              flex: 2,
              child: Center(
                  child: _buildGreenBtn(
                      "VIEW DOCS", () => _showDocumentDialog(vehicle)))),
          Expanded(
              flex: 2,
              child: Text(vehicle['status'],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: _getStatusColor(vehicle['status']),
                      fontWeight: FontWeight.bold))),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (vehicle['status'] == 'Pending') ...[
                  _buildGreenBtn("APPROVE",
                      () => updateVehicleStatus(vehicle['_id'], "Approved")),
                  const SizedBox(width: 4),
                  _buildGreenBtn("REJECT",
                      () => updateVehicleStatus(vehicle['_id'], "Rejected")),
                ] else ...[
                  _buildGreenBtn("ARCHIVE",
                      () => updateVehicleStatus(vehicle['_id'], "Rejected"),
                      isArchive: true),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(String label) {
    bool isActive = activeTab == label;
    return GestureDetector(
      onTap: () {
        setState(() => activeTab = label);
        // Log tab change
        _logAudit(
          'VIEW',
          'VEHICLE',
          "Filtered vehicles by status: $label",
        );
      },
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(label,
            style: TextStyle(
                color: isActive ? Colors.white : Colors.black54,
                fontWeight: FontWeight.bold)),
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
              Text("VEHICLE MANAGEMENT",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            ],
          ),
          const Text("ADMIN PANEL",
              style: TextStyle(fontWeight: FontWeight.bold)),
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
