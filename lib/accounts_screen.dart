import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'sidebar.dart';
import 'accounts_list_screen.dart';
import 'services/api_service.dart';
import 'config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  String activeSubTab = "PENDING";
  List<dynamic> allUsers = [];
  List<dynamic> filteredBySearch = [];
  bool isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchUsersFromDB();
  }

  // ================= AUDIT LOGGING HELPER =================
  Future<void> _logAudit(String action, String entity, String details,
      {String? entityId, String? entityName}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      await http.post(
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
        }),
      );
      debugPrint("✅ Audit logged: $action - $entity");
    } catch (e) {
      debugPrint("❌ Audit log error: $e");
    }
  }

  // --- 1. FETCH DATA FROM BACKEND ---
  Future<void> _fetchUsersFromDB() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final users = await ApiService.fetchAllUsers();
      if (!mounted) return;

      setState(() {
        allUsers = users;
        filteredBySearch = users;
        isLoading = false;
      });

      debugPrint("FETCHED ${allUsers.length} users total.");
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Connection Error: check your server.")),
        );
      }
    }
  }

  // --- 2. SEARCH LOGIC ---
  void _onSearchChanged(String query) {
    setState(() {
      filteredBySearch = allUsers.where((user) {
        final name = (user['name'] ?? "").toString().toLowerCase();
        final email = (user['email'] ?? "").toString().toLowerCase();
        return name.contains(query.toLowerCase()) ||
            email.contains(query.toLowerCase());
      }).toList();
    });
  }

  // --- 3. UPDATE USER STATUS WITH AUDIT LOGS ---
  Future<void> _updateStatus(String userId, String newStatus) async {
    try {
      // Find user details for audit log
      final user = allUsers.firstWhere(
        (u) => u['_id'] == userId,
        orElse: () => null,
      );
      final userName = user?['name'] ?? 'Unknown';
      final userEmail = user?['email'] ?? 'No email';
      final oldStatus = user?['status'] ?? 'pending';

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Processing ${newStatus.toUpperCase()}..."),
          duration: const Duration(seconds: 1),
        ),
      );

      final response = await ApiService.updateUserStatus(userId, newStatus);

      if (response != null) {
        // Log audit based on action
        if (newStatus.toLowerCase() == 'active') {
          await _logAudit(
            'APPROVE',
            'USER',
            'Approved user account: $userName ($userEmail)',
            entityId: userId,
            entityName: userName,
          );
        } else if (newStatus.toLowerCase() == 'rejected') {
          await _logAudit(
            'REJECT',
            'USER',
            'Rejected user registration: $userName ($userEmail)',
            entityId: userId,
            entityName: userName,
          );
        } else if (newStatus.toLowerCase() == 'pending') {
          await _logAudit(
            'RESTORE',
            'USER',
            'Restored user account: $userName ($userEmail) from rejected status',
            entityId: userId,
            entityName: userName,
          );
        }

        // RE-FETCH after status change
        _fetchUsersFromDB();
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
          const SideNav(activeRoute: '/accounts'),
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
                            child: Container(
                              color: Colors.grey[350],
                              child: isLoading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF176F63),
                                      ),
                                    )
                                  : RefreshIndicator(
                                      onRefresh: _fetchUsersFromDB,
                                      child: ListView(
                                        padding: const EdgeInsets.all(8),
                                        children: _buildDynamicList(),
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

  // --- 4. DYNAMIC LIST FILTERING ---
  List<Widget> _buildDynamicList() {
    final filteredUsers = filteredBySearch.where((user) {
      String statusFromDB =
          (user['status'] ?? 'pending').toString().toUpperCase();
      return statusFromDB == activeSubTab;
    }).toList();

    if (filteredUsers.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Column(
              children: [
                const Icon(Icons.person_search, size: 50, color: Colors.grey),
                const SizedBox(height: 10),
                Text(
                  "NO $activeSubTab ACCOUNTS FOUND",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    return filteredUsers.map((user) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: _buildTableRow(
          user['_id'],
          user['name'] ?? "Unknown",
          user['blockLot'] ?? user['blocklot'] ?? "N/A",
          (user['role'] ?? "resident").toString().toUpperCase(),
          user['mobileNumber'] ?? "N/A",
          user['email'] ?? "N/A",
          (user['status'] ?? "pending").toString().toUpperCase(),
          activeSubTab == "PENDING"
              ? ["VIEW", "APPROVE", "REJECT"]
              : ["VIEW", "RESTORE"],
        ),
      );
    }).toList();
  }

  // --- UI COMPONENTS ---

  Widget _buildTableRow(
    String id,
    String name,
    String address,
    String role,
    String contact,
    String email,
    String status,
    List<String> actions,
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
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              address,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              role,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              contact,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: status == "REJECTED" ? Colors.red : Colors.orange,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children:
                  actions.map((label) => _buildActionBtn(label, id)).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, String id) {
    Color btnColor = const Color(0xFF176F63);
    if (label == "REJECT") btnColor = Colors.red.shade700;
    if (label == "APPROVE") btnColor = Colors.green.shade700;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: SizedBox(
        width: 75,
        height: 22,
        child: ElevatedButton(
          onPressed: () async {
            if (label == "APPROVE") await _updateStatus(id, "active");
            if (label == "REJECT") await _updateStatus(id, "rejected");
            if (label == "RESTORE") await _updateStatus(id, "pending");
            if (label == "VIEW") {
              await _showProofDialog(id);
              _fetchUsersFromDB();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: btnColor,
            padding: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 8,
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }

  // ================= IMPROVED VIEW PROOF DIALOG =================
  Future<void> _showProofDialog(String userId) async {
    final user = allUsers.firstWhere((u) => u['_id'] == userId);
    final String? proofPath = user['proofOfResidencyPath'];
    String displayUrl = "";

    if (proofPath != null && proofPath.isNotEmpty) {
      if (proofPath.startsWith('http')) {
        displayUrl = proofPath;
      } else {
        String baseUrl = AppConfig.apiUrl.replaceAll('/api', '');
        String cleanPath =
            proofPath.startsWith('/') ? proofPath.substring(1) : proofPath;
        displayUrl = '$baseUrl/$cleanPath';
      }
    }

    await showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: 550,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: const Color(0xFF176F63).withOpacity(0.1),
                    child: const Icon(
                      Icons.assignment_ind,
                      color: Color(0xFF176F63),
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          (user['name'] ?? 'N/A').toString().toUpperCase(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          "Resident Verification",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Divider(height: 32),
              Row(
                children: [
                  _infoTile(Icons.home, "BLOCK/LOT", user['blockLot'] ?? "N/A"),
                  const SizedBox(width: 40),
                  _infoTile(
                    Icons.phone,
                    "CONTACT",
                    user['mobileNumber'] ?? "N/A",
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _infoTile(Icons.email, "EMAIL ADDRESS", user['email'] ?? "N/A"),
              const SizedBox(height: 24),
              const Text(
                "SUBMITTED PROOF OF RESIDENCY",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: displayUrl.isNotEmpty
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          displayUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, loadingProgress) {
                            if (loadingProgress == null) return child;
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          },
                          errorBuilder: (context, error, stackTrace) =>
                              _errorPlaceholder(),
                        ),
                      )
                    : const Center(child: Text("No proof uploaded.")),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176F63),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    "CLOSE VIEW",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: const Color(0xFF176F63)),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _errorPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.broken_image, size: 40, color: Colors.grey),
          SizedBox(height: 8),
          Text(
            "Could not load image",
            style: TextStyle(fontSize: 11, color: Colors.grey),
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
              Icon(Icons.people_alt_outlined, size: 40),
              SizedBox(width: 12),
              Text(
                "ACCOUNTS",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          _buildAdminProfile(),
        ],
      ),
    );
  }

  Widget _buildAdminProfile() {
    return Row(
      children: [
        const Icon(Icons.notifications_none, size: 30),
        const SizedBox(width: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: const [
              Icon(Icons.account_circle_outlined),
              SizedBox(width: 8),
              Text("ADMIN", style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 250,
                height: 40,
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  decoration: InputDecoration(
                    hintText: "SEARCH",
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.grey[200],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(4),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              _buildTopTab("ACCOUNT APPROVAL", isActive: true),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountsListScreen(),
                  ),
                ).then((_) => _fetchUsersFromDB()),
                child: _buildTopTab("ACCOUNTS", isActive: false),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => activeSubTab = "PENDING"),
                  child: _buildSubTab(
                    "PENDING",
                    isActive: activeSubTab == "PENDING",
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => activeSubTab = "REJECTED"),
                  child: _buildSubTab(
                    "REJECTED",
                    isActive: activeSubTab == "REJECTED",
                  ),
                ),
              ),
            ],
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
          top: BorderSide(width: 1.5),
          bottom: BorderSide(width: 1.5),
        ),
      ),
      child: Row(
        children: const [
          Expanded(
            flex: 2,
            child: Text(
              "NAME",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ADDRESS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              "ROLE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "CONTACT",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              "EMAIL",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "STATUS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTIONS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopTab(String text, {required bool isActive}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.black54,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildSubTab(String text, {required bool isActive}) {
    return Container(
      height: 35,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.black,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }
}
