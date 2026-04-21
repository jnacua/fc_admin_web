import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'sidebar.dart';
import 'create_thread_dialog.dart';
import 'config.dart';

class CommunityScreen extends StatefulWidget {
  const CommunityScreen({super.key});

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  List<dynamic> _threads = [];
  List<dynamic> _filteredThreads = [];
  bool _isLoading = true;

  final TextEditingController _searchController = TextEditingController();
  String _currentSort = "NEWEST";
  String _currentFilter = "ALL";

  @override
  void initState() {
    super.initState();
    _fetchThreads();
    _searchController.addListener(_applyFilters);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchThreads() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      if (token == null) {
        setState(() => _isLoading = false);
        return;
      }

      final response = await http
          .get(
            Uri.parse('${AppConfig.apiUrl}/forum/all'),
            headers: {
              'Authorization': 'Bearer $token',
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        setState(() {
          _threads = json.decode(response.body);
          _applyFilters();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    List<dynamic> results = List.from(_threads);

    // 1. Search Logic
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      results = results.where((t) {
        final title = (t['title'] ?? "").toString().toLowerCase();
        return title.contains(query);
      }).toList();
    }

    // 2. Archive Toggle Logic
    if (_currentFilter == "REJECTED") {
      results = results
          .where(
            (t) => (t['status'] ?? "").toString().toUpperCase() == "REJECTED",
          )
          .toList();
    } else {
      results = results
          .where(
            (t) => (t['status'] ?? "").toString().toUpperCase() != "REJECTED",
          )
          .toList();
    }

    // 3. Sort Logic
    if (_currentSort == "NEWEST") {
      results.sort(
        (a, b) => (b['createdAt'] ?? "").compareTo(a['createdAt'] ?? ""),
      );
    } else if (_currentSort == "A-Z") {
      results.sort(
        (a, b) => (a['title'] ?? "").toString().compareTo(
          (b['title'] ?? "").toString(),
        ),
      );
    }

    setState(() => _filteredThreads = results);
  }

  void _viewThreadDetails(dynamic thread) {
    List<dynamic> likes = thread['likes'] ?? [];
    List<dynamic> comments = thread['comments'] ?? [];

    String? imageUrl = thread['image'] ?? thread['imagePath'];
    String displayUrl = "";

    if (imageUrl != null && imageUrl.isNotEmpty) {
      if (imageUrl.startsWith('http')) {
        displayUrl = imageUrl;
      } else {
        String baseUrl = AppConfig.apiUrl.replaceAll('/api', '');
        displayUrl =
            '$baseUrl/${imageUrl.startsWith('/') ? imageUrl.substring(1) : imageUrl}';
      }
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(
          thread['title']?.toString().toUpperCase() ?? "THREAD DETAILS",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (displayUrl.isNotEmpty) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      displayUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Container(
                          height: 200,
                          color: Colors.grey[200],
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 150,
                        width: double.infinity,
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.grey,
                          size: 50,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                const Text(
                  "CONTENT:",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 4),
                Text(thread['content'] ?? "No content provided."),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Icon(
                      Icons.thumb_up,
                      color: Color(0xFF176F63),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "${likes.length} Likes",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const Divider(height: 30),
                Text(
                  "COMMENTS (${comments.length}):",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 10),
                if (comments.isEmpty)
                  const Text(
                    "No comments yet.",
                    style: TextStyle(
                      fontStyle: FontStyle.italic,
                      color: Colors.grey,
                    ),
                  )
                else
                  ...comments
                      .map(
                        (c) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.grey[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c['userName'] ?? "User",
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF176F63),
                                ),
                              ),
                              Text(c['text'] ?? ""),
                            ],
                          ),
                        ),
                      )
                      .toList(),
              ],
            ),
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

  Future<void> _archiveThread(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');
      final response = await http.patch(
        Uri.parse('${AppConfig.apiUrl}/forum/review/$id'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': 'Rejected'}),
      );
      if (response.statusCode == 200) {
        _fetchThreads();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Thread Archived")));
      }
    } catch (e) {
      debugPrint("Archive error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/community'),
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
                          _buildControls(context),
                          _buildTableHeader(),
                          _buildTableBody(),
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
              Icon(Icons.people_outline, size: 40, color: Colors.black),
              SizedBox(width: 12),
              Text(
                "COMMUNITY",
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
    return Container(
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
    );
  }

  Widget _buildControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          _buildSearchBar(),
          const Spacer(),
          _buildDropdown(_currentSort, ["NEWEST", "OLDEST", "A-Z"], (val) {
            setState(() => _currentSort = val!);
            _applyFilters();
          }),
          const SizedBox(width: 12),
          _buildFilterBtn("ALL", "ALL"),
          const SizedBox(width: 8),
          _buildFilterBtn("ARCHIVED", "REJECTED"),
          const SizedBox(width: 20),
          _buildCreateBtn(context),
        ],
      ),
    );
  }

  Widget _buildFilterBtn(String label, String statusKey) {
    bool isActive = _currentFilter == statusKey;
    return ElevatedButton(
      onPressed: () {
        setState(() => _currentFilter = statusKey);
        _applyFilters();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isActive ? const Color(0xFF176F63) : Colors.grey[300],
        foregroundColor: isActive ? Colors.white : Colors.black54,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
          side: const BorderSide(color: Colors.black54),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  Widget _buildSearchBar() {
    return SizedBox(
      width: 300,
      height: 40,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey[300],
          border: Border.all(color: Colors.black54),
          borderRadius: BorderRadius.circular(4),
        ),
        child: TextField(
          controller: _searchController,
          textAlignVertical: TextAlignVertical.center,
          decoration: const InputDecoration(
            hintText: "SEARCH BY TITLE",
            hintStyle: TextStyle(
              color: Colors.black54,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            prefixIcon: Icon(Icons.search, size: 20, color: Colors.black54),
            border: InputBorder.none,
            isDense: true,
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(
    String value,
    List<String> items,
    Function(String?) onChanged,
  ) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black54),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
            color: Colors.black54,
          ),
          onChanged: onChanged,
          items: items
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildCreateBtn(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: () async {
          final result = await showDialog(
            context: context,
            builder: (context) => const CreateThreadDialog(),
          );
          if (result == true) _fetchThreads();
        },
        icon: const Icon(
          Icons.add_circle_outline,
          size: 18,
          color: Colors.black54,
        ),
        label: const Text(
          "CREATE THREAD",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black54,
            fontSize: 13,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[300],
          elevation: 0,
          side: const BorderSide(color: Colors.grey),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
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
            flex: 4,
            child: Text(
              "THREAD TITLE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "AUTHOR",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "DATE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTIONS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableBody() {
    if (_isLoading)
      return const Expanded(
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF176F63)),
        ),
      );
    if (_filteredThreads.isEmpty)
      return const Expanded(
        child: Center(
          child: Text(
            "NO THREADS FOUND",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      );

    return Expanded(
      child: Container(
        color: Colors.grey[350],
        child: ListView.builder(
          padding: const EdgeInsets.all(8),
          itemCount: _filteredThreads.length,
          itemBuilder: (context, index) {
            final thread = _filteredThreads[index];
            String author = "ADMIN";
            if (thread['userId'] is Map)
              author = thread['userId']['name'] ?? "ADMIN";

            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: _buildTableRow(
                (thread['title'] ?? 'UNTITLED').toString().toUpperCase(),
                author,
                thread['createdAt']?.toString().substring(0, 10) ?? "N/A",
                (thread['status'] ?? 'PENDING').toString().toUpperCase(),
                thread,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTableRow(
    String title,
    String author,
    String date,
    String status,
    dynamic thread,
  ) {
    bool isArchived = status == "REJECTED";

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
            flex: 4,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              author,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              date,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                _buildActionBtn("VIEW", () => _viewThreadDetails(thread)),
                const SizedBox(height: 4),
                if (!isArchived)
                  _buildActionBtn(
                    "ARCHIVE",
                    () => _archiveThread(thread['_id']),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, VoidCallback onTap) {
    return SizedBox(
      width: 80,
      height: 24,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF176F63),
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
