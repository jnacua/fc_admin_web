import 'package:flutter/material.dart';
import 'sidebar.dart';
import 'create_announcement.dart';
import 'services/api_service.dart';

class AnnouncementsScreen extends StatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  State<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends State<AnnouncementsScreen> {
  List<dynamic> _allAnnouncements = [];
  List<dynamic> _filteredAnnouncements = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  bool _isAscending = false;
  String _selectedFilterType = 'ALL';
  bool _showArchivedOnly = false;

  @override
  void initState() {
    super.initState();
    _fetchAnnouncements();
  }

  // ==========================================
  // 1. DATA FETCHING & FILTERING
  // ==========================================
  Future<void> _fetchAnnouncements() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final dynamic responseData = await ApiService.getAnnouncements();
      if (mounted) {
        setState(() {
          if (responseData is Map && responseData.containsKey('data')) {
            _allAnnouncements = List<dynamic>.from(responseData['data']);
          } else if (responseData is List) {
            _allAnnouncements = responseData;
          } else {
            _allAnnouncements = [];
          }
          // ✅ Re-apply filters whenever we get new data
          _applyFilters();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredAnnouncements = _allAnnouncements.where((item) {
        final title = (item['title'] ?? '').toString().toLowerCase();
        final type = (item['type'] ?? 'GENERAL').toString().toUpperCase();

        // ✅ FIX: Force the status to Uppercase before comparing to 'ARCHIVED'
        final status = (item['status'] ?? 'PUBLISHED').toString().toUpperCase();

        final searchLower = _searchController.text.toLowerCase();

        bool matchesSearch = title.contains(searchLower);

        // ✅ CORE LOGIC: Strict Case-Insensitive comparison
        bool matchesStatus = _showArchivedOnly
            ? (status == 'ARCHIVED')
            : (status != 'ARCHIVED');

        bool matchesType =
            (_selectedFilterType == 'ALL') || (type == _selectedFilterType);

        return matchesSearch && matchesStatus && matchesType;
      }).toList();

      _sortList();
    });
  }

  void _sortList() {
    _filteredAnnouncements.sort((a, b) {
      DateTime dateA = DateTime.parse(
        a['createdAt'] ?? DateTime.now().toString(),
      );
      DateTime dateB = DateTime.parse(
        b['createdAt'] ?? DateTime.now().toString(),
      );
      return _isAscending ? dateA.compareTo(dateB) : dateB.compareTo(dateA);
    });
  }

  void _handleSort() {
    setState(() {
      _isAscending = !_isAscending;
      _sortList();
    });
  }

  // ==========================================
  // 2. ACTIONS (PIN, VIEW, ARCHIVE/RESTORE)
  // ==========================================

  Future<void> _updateStatus(String id, String status, bool isPinned) async {
    try {
      bool success = await ApiService.updateAnnouncementStatus(
        id,
        status,
        isPinned,
      );

      if (success) {
        // ✅ 🚀 RE-FETCH: Get the updated status from the DB immediately
        await _fetchAnnouncements();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                status == 'ARCHIVED'
                    ? "📁 Moved to Archive"
                    : (status == 'PUBLISHED'
                          ? "✅ Restored to Active"
                          : "📌 Status Updated"),
              ),
              backgroundColor: const Color(0xFF176F63),
              duration: const Duration(seconds: 1),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("⚠️ Failed to update status")),
          );
        }
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  void _viewAnnouncement(dynamic item) {
    // Check if there is an image URL in the 'file' field
    final String? imageUrl = item['file'];

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "View",
      pageBuilder: (context, anim1, anim2) => Center(
        child: Container(
          width: 600,
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.black, width: 2),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10)],
          ),
          child: Material(
            borderRadius: BorderRadius.circular(15),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      color: Color(0xFF176F63),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(13),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline, color: Colors.white),
                        const SizedBox(width: 10),
                        const Text(
                          "ANNOUNCEMENT DETAILS",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.grey[200],
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item['type']?.toString().toUpperCase() ?? "GENERAL",
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 15),
                        Text(
                          item['title']?.toString().toUpperCase() ?? "",
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          "Posted on: ${item['createdAt']?.toString().split('T')[0]}",
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        const Divider(height: 40),

                        // ✅ IMAGE SECTION ADDED HERE
                        if (imageUrl != null && imageUrl.isNotEmpty) ...[
                          const Text(
                            "ATTACHMENT:",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              imageUrl,
                              width: double.infinity,
                              fit: BoxFit.cover,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(20.0),
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  },
                              errorBuilder: (context, error, stackTrace) {
                                return Container(
                                  height: 150,
                                  width: double.infinity,
                                  color: Colors.grey[300],
                                  child: const Icon(
                                    Icons.broken_image,
                                    size: 50,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        Text(
                          item['content'] ?? "",
                          style: const TextStyle(fontSize: 16, height: 1.5),
                        ),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        children: [
          const SideNav(activeRoute: '/announcements'),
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
                        children: [
                          _buildControlsRow(),
                          _buildTableHeaders(),
                          Expanded(
                            child: Container(
                              color: Colors.grey[400],
                              padding: const EdgeInsets.all(16),
                              child: _isLoading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF176F63),
                                      ),
                                    )
                                  : _filteredAnnouncements.isEmpty
                                  ? const Center(
                                      child: Text(
                                        "NO DATA FOUND",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  : ListView.separated(
                                      itemCount: _filteredAnnouncements.length,
                                      separatorBuilder: (context, index) =>
                                          const SizedBox(height: 10),
                                      itemBuilder: (context, index) =>
                                          _buildAnnouncementRow(
                                            item: _filteredAnnouncements[index],
                                            isWhite: index % 2 != 0,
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
          const Row(
            children: [
              Icon(Icons.campaign, size: 38),
              SizedBox(width: 12),
              Text(
                "ANNOUNCEMENTS",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          _buildAdminProfile(),
        ],
      ),
    );
  }

  Widget _buildControlsRow() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 45,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.grey.shade600),
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => _applyFilters(),
                decoration: const InputDecoration(
                  hintText: "SEARCH...",
                  prefixIcon: Icon(Icons.search),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildControlBtn(
            "SORT",
            _isAscending ? Icons.arrow_upward : Icons.arrow_downward,
            _handleSort,
          ),
          const SizedBox(width: 12),
          Container(
            height: 45,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.grey.shade600),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedFilterType,
                items: ['ALL', 'GENERAL', 'EMERGENCY', 'EVENT', 'BILLINGS'].map(
                  (String val) {
                    return DropdownMenuItem<String>(
                      value: val,
                      child: Text(
                        val,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    );
                  },
                ).toList(),
                onChanged: (val) {
                  setState(() => _selectedFilterType = val!);
                  _applyFilters();
                },
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildControlBtn(
            _showArchivedOnly ? "VIEW ACTIVE" : "VIEW ARCHIVE",
            _showArchivedOnly ? Icons.visibility : Icons.archive,
            () {
              setState(() => _showArchivedOnly = !_showArchivedOnly);
              _applyFilters();
            },
            color: _showArchivedOnly ? const Color(0xFF176F63) : null,
            textColor: _showArchivedOnly ? Colors.white : null,
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: () async {
              final result = await showDialog<bool>(
                context: context,
                builder: (context) => const CreateAnnouncementDialog(),
              );
              if (result == true) _fetchAnnouncements();
            },
            icon: const Icon(Icons.add_circle_outline, size: 18),
            label: const Text("NEW"),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey[300],
              foregroundColor: Colors.black,
              side: const BorderSide(color: Colors.black),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeaders() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.black, width: 1.5),
          bottom: BorderSide(color: Colors.black, width: 1.5),
        ),
      ),
      child: const Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              "TITLE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "TYPE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "DATE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "STATUS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTIONS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnnouncementRow({required dynamic item, bool isWhite = false}) {
    final String id = item['_id'] ?? '';
    final String title = item['title'] ?? 'UNTITLED';
    final String type = item['type'] ?? 'GENERAL';
    final String status = item['status'] ?? 'PUBLISHED';
    final bool isPinned = item['isPinned'] ?? false;
    final String date = item['createdAt']?.toString().split('T')[0] ?? 'N/A';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: isWhite ? Colors.white : Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isPinned ? const Color(0xFF176F63) : Colors.black54,
          width: isPinned ? 2.5 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              title.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              type.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              date,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              status.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                if (status.toUpperCase() != 'ARCHIVED') ...[
                  _buildActionBtn(
                    isPinned ? "UNPIN" : "PIN",
                    () => _updateStatus(id, status, !isPinned),
                    color: isPinned ? Colors.orange[800] : null,
                  ),
                  const SizedBox(height: 4),
                ],
                _buildActionBtn("VIEW", () => _viewAnnouncement(item)),
                const SizedBox(height: 4),
                if (status.toUpperCase() != 'ARCHIVED')
                  _buildActionBtn(
                    "ARCHIVE",
                    () => _updateStatus(id, "ARCHIVED", isPinned),
                    color: Colors.red[900],
                  )
                else
                  _buildActionBtn(
                    "RESTORE",
                    () => _updateStatus(id, "PUBLISHED", isPinned),
                    color: Colors.blue[900],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String text, VoidCallback onTap, {Color? color}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 80,
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: color ?? const Color(0xFF176F63),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildControlBtn(
    String label,
    IconData icon,
    VoidCallback onTap, {
    Color? color,
    Color? textColor,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 45,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: color ?? Colors.grey[300],
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.grey.shade600),
        ),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: textColor ?? Colors.black,
              ),
            ),
            const SizedBox(width: 4),
            Icon(icon, size: 20, color: textColor ?? Colors.black),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminProfile() {
    return const Row(
      children: [
        Icon(Icons.account_circle, size: 30),
        SizedBox(width: 8),
        Text("ADMIN", style: TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}
