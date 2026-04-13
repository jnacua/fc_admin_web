import 'package:flutter/material.dart';
import 'sidebar.dart';
import 'accounts_screen.dart';
import 'edit_profile.dart'; // Ensure this file has the EditProfileDialog class
import 'services/api_service.dart';
import 'config.dart';

class AccountsListScreen extends StatefulWidget {
  const AccountsListScreen({super.key});

  @override
  State<AccountsListScreen> createState() => _AccountsListScreenState();
}

class _AccountsListScreenState extends State<AccountsListScreen> {
  String activeSubTab = "USERS";
  late Future<List<dynamic>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _usersFuture = ApiService.fetchAllUsers();
  }

  void _refreshData() {
    setState(() {
      _usersFuture = ApiService.fetchAllUsers();
    });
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
                          _buildControls(),
                          _buildTableHeader(),
                          Expanded(
                            child: Container(
                              color: Colors.grey[350],
                              child: FutureBuilder<List<dynamic>>(
                                future: _usersFuture,
                                builder: (context, snapshot) {
                                  if (snapshot.connectionState ==
                                      ConnectionState.waiting) {
                                    return const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF176F63),
                                      ),
                                    );
                                  } else if (snapshot.hasError) {
                                    return Center(
                                      child: Text("Error: ${snapshot.error}"),
                                    );
                                  } else if (!snapshot.hasData ||
                                      snapshot.data!.isEmpty) {
                                    return const Center(
                                      child: Text(
                                        "No users found in database.",
                                      ),
                                    );
                                  }

                                  final filteredUsers = snapshot.data!.where((
                                    user,
                                  ) {
                                    final status = (user['status'] ?? 'pending')
                                        .toString()
                                        .toLowerCase();
                                    final role = (user['role'] ?? 'resident')
                                        .toString()
                                        .toUpperCase();

                                    if (activeSubTab == "USERS") {
                                      return status == "active" &&
                                          role == "RESIDENT";
                                    } else if (activeSubTab == "OFFICERS") {
                                      return role == "OFFICER" ||
                                          role == "ADMIN";
                                    } else if (activeSubTab == "ARCHIVED") {
                                      return status == "archived";
                                    }
                                    return false;
                                  }).toList();

                                  if (filteredUsers.isEmpty) {
                                    return Center(
                                      child: Text("No $activeSubTab found."),
                                    );
                                  }

                                  return ListView.builder(
                                    padding: const EdgeInsets.all(8),
                                    itemCount: filteredUsers.length,
                                    itemBuilder: (context, index) {
                                      final user = filteredUsers[index];
                                      return Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8.0,
                                        ),
                                        child: _buildTableRow(
                                          context,
                                          user, // Pass the whole user object
                                          user['_id'] ?? '',
                                          user['name'] ?? 'No Name',
                                          user['blockLot'] ?? 'N/A',
                                          (user['role'] ?? 'resident')
                                              .toString()
                                              .toUpperCase(),
                                          user['mobileNumber'] ?? 'N/A',
                                          user['email'] ?? 'N/A',
                                          (user['status'] ?? 'active')
                                              .toString()
                                              .toUpperCase(),
                                          activeSubTab == "ARCHIVED"
                                              ? ["VIEW", "RESTORE"]
                                              : ["VIEW", "EDIT", "ARCHIVE"],
                                        ),
                                      );
                                    },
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

  // ================= UI COMPONENTS =================

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.people_alt_outlined, size: 40, color: Colors.black),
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
            color: Colors.white,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: Row(
            children: const [
              Icon(Icons.account_circle_outlined, size: 28),
              SizedBox(width: 8),
              Text(
                "ADMIN",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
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
                width: 300,
                height: 40,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: "SEARCH",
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
              GestureDetector(
                onTap: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AccountsScreen(),
                  ),
                ),
                child: _buildTopTab("ACCOUNT APPROVAL", isActive: false),
              ),
              const SizedBox(width: 10),
              _buildTopTab("ACCOUNTS", isActive: true),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => activeSubTab = "USERS"),
                  child: _buildSubTab(
                    "USERS",
                    isActive: activeSubTab == "USERS",
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => activeSubTab = "OFFICERS"),
                  child: _buildSubTab(
                    "OFFICERS",
                    isActive: activeSubTab == "OFFICERS",
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => activeSubTab = "ARCHIVED"),
                  child: _buildSubTab(
                    "ARCHIVED",
                    isActive: activeSubTab == "ARCHIVED",
                  ),
                ),
              ),
            ],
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
            flex: 3,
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

  Widget _buildTableRow(
    BuildContext context,
    dynamic user,
    String userId,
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
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 3,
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
                color: status == "ARCHIVED" ? Colors.red : Colors.green,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: actions
                  .map((label) => _buildActionBtn(context, user, userId, label))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(
    BuildContext context,
    dynamic user,
    String userId,
    String label,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: SizedBox(
        width: 70,
        height: 22,
        child: ElevatedButton(
          onPressed: () async {
            if (label == "ARCHIVE") {
              await ApiService.archiveUser(userId);
              _refreshData();
            } else if (label == "RESTORE") {
              await ApiService.updateUserStatus(userId, "active");
              _refreshData();
            } else if (label == "VIEW") {
              _showUserDetailDialog(user); // Pass the user map
            } else if (label == "EDIT") {
              final result = await showDialog(
                context: context,
                builder: (context) =>
                    EditProfileDialog(resident: user), // Opens your edit screen
              );
              if (result == true) _refreshData();
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: label == "ARCHIVE"
                ? Colors.red[900]
                : const Color(0xFF176F63),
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

  void _showUserDetailDialog(dynamic user) {
    final String? proofPath = user['proofOfResidencyPath'];
    String displayUrl = "";

    // ✅ CLOUDINARY LOGIC: Check if path is a full URL or local path
    if (proofPath != null && proofPath.isNotEmpty) {
      if (proofPath.startsWith('http')) {
        displayUrl = proofPath; // Full Cloudinary URL
      } else {
        // Old local path fallback
        String baseUrl = AppConfig.apiUrl.replaceAll('/api', '');
        String cleanPath = proofPath.startsWith('/')
            ? proofPath.substring(1)
            : proofPath;
        displayUrl = '$baseUrl/$cleanPath';
      }
    }

    debugPrint("📸 RESIDENCY PROOF URL: $displayUrl");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Text("User Details: ${user['name']}"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _infoRow(Icons.home, "Address", user['blockLot'] ?? 'N/A'),
              _infoRow(Icons.phone, "Contact", user['mobileNumber'] ?? 'N/A'),
              _infoRow(Icons.email, "Email", user['email'] ?? 'N/A'),
              _infoRow(Icons.person, "Role", user['role'] ?? 'RESIDENT'),
              const Divider(),
              const Text(
                "Proof of Residency:",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: displayUrl.isNotEmpty
                    ? Image.network(
                        displayUrl,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20.0),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20.0),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.broken_image,
                                      color: Colors.grey,
                                      size: 40,
                                    ),
                                    Text(
                                      "Unable to load proof image.",
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      )
                    : Container(
                        height: 100,
                        width: double.infinity,
                        color: Colors.grey[200],
                        child: const Center(child: Text("No proof uploaded.")),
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

  Widget _infoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF176F63)),
          const SizedBox(width: 8),
          Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
