import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'sidebar.dart';
import 'add_residents.dart';
import 'edit_resident.dart';
import 'services/api_service.dart';
import 'config.dart';

class HomeownersScreen extends StatefulWidget {
  const HomeownersScreen({super.key});

  @override
  State<HomeownersScreen> createState() => _HomeownersScreenState();
}

class _HomeownersScreenState extends State<HomeownersScreen> {
  String activeSubTab = "ACTIVE";
  late Future<List<dynamic>> _residentsFuture;
  bool _isPrinting = false;

  // Search and Filter State
  String searchQuery = "";
  String selectedBlock = "ALL BLOCKS";
  String selectedType = "ALL TYPES";

  @override
  void initState() {
    super.initState();
    _residentsFuture = ApiService.fetchAllUsers();
  }

  void _refreshData() {
    setState(() {
      _residentsFuture = ApiService.fetchAllUsers();
    });
  }

  // ✅ Helper function to get display name (handles tenants showing original owner)
  String _getDisplayName(dynamic res) {
    final type = (res['type'] ?? 'OWNER').toString().toUpperCase();
    final name = (res['name'] ?? 'No Name').toString();
    final originalOwner = res['originalOwnerName'];

    if (type == 'TENANT' && originalOwner != null && originalOwner.isNotEmpty) {
      return '$name (Tenant of $originalOwner)';
    }
    return name;
  }

  // ✅ Helper function to get display type with color
  Widget _getTypeChip(String type) {
    final isTenant = type.toUpperCase() == 'TENANT';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isTenant ? Colors.orange.shade100 : Colors.green.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        type,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 11,
          color: isTenant ? Colors.orange.shade800 : Colors.green.shade800,
        ),
      ),
    );
  }

  // ✅ Generate PDF Report for Homeowners
  Future<void> _generatePDFReport() async {
    setState(() => _isPrinting = true);

    try {
      final residents = await _residentsFuture;
      if (residents == null || residents.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No residents data to generate report")),
        );
        setState(() => _isPrinting = false);
        return;
      }

      final pdf = pw.Document();

      // Add cover page
      pdf.addPage(
        pw.MultiPage(
          build: (context) => [
            pw.Center(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.SizedBox(height: 200),
                  pw.Text(
                    'FIESTA CASITAS',
                    style: pw.TextStyle(
                        fontSize: 28, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(
                    'HOMEOWNERS REPORT',
                    style: pw.TextStyle(
                        fontSize: 24, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    'Generated on: ${DateTime.now().toString().substring(0, 19)}',
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
                  ),
                  pw.SizedBox(height: 20),
                  pw.Text(
                    'Total Homeowners: ${residents.length}',
                    style: pw.TextStyle(
                        fontSize: 14, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

      // Add residents data page
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          orientation: pw.PageOrientation.landscape,
          build: (context) => [
            pw.Header(
              level: 0,
              child: pw.Text(
                'RESIDENTS DETAILS',
                style:
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Table.fromTextArray(
              headers: [
                'Name',
                'Address',
                'Type',
                'Contact',
                'Email',
                'Status'
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 10,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey300,
              ),
              cellAlignment: pw.Alignment.centerLeft,
              cellPadding: const pw.EdgeInsets.all(5),
              data: residents.map((res) {
                final name = _getDisplayName(res);
                final address = res['blockLot'] ?? 'N/A';
                final type = (res['type'] ?? 'OWNER').toString().toUpperCase();
                final contact = res['mobileNumber'] ?? 'N/A';
                final email = res['email'] ?? 'N/A';
                final status =
                    (res['status'] ?? 'ACTIVE').toString().toUpperCase();
                return [name, address, type, contact, email, status];
              }).toList(),
            ),
            pw.SizedBox(height: 30),
            pw.Text(
              'End of Report',
              style: pw.TextStyle(fontSize: 10, color: PdfColors.grey500),
              textAlign: pw.TextAlign.center,
            ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'Homeowners_Report_${DateTime.now().toIso8601String()}.pdf',
      );
    } catch (e) {
      print("❌ Error generating PDF: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Error generating report: $e"),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isPrinting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/homeowners'),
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
                          Expanded(
                            child: Container(
                              color: Colors.grey[350],
                              child: FutureBuilder<List<dynamic>>(
                                future: _residentsFuture,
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
                                      child: Text("No residents found."),
                                    );
                                  }

                                  final filteredList =
                                      snapshot.data!.where((user) {
                                    final status = (user['status'] ?? 'pending')
                                        .toString()
                                        .toUpperCase();
                                    final role = (user['role'] ?? 'resident')
                                        .toString()
                                        .toUpperCase();
                                    final name = (user['name'] ?? '')
                                        .toString()
                                        .toUpperCase();
                                    final block = (user['blockLot'] ?? '')
                                        .toString()
                                        .toUpperCase();
                                    final email = (user['email'] ?? '')
                                        .toString()
                                        .toUpperCase();
                                    final type = (user['type'] ?? 'OWNER')
                                        .toString()
                                        .trim()
                                        .toUpperCase();

                                    if (role != "RESIDENT" && role != "USER")
                                      return false;
                                    if (activeSubTab == "ACTIVE" &&
                                        status != "ACTIVE") return false;
                                    if (activeSubTab == "ARCHIVED" &&
                                        status != "ARCHIVED") return false;

                                    if (searchQuery.isNotEmpty) {
                                      bool matchesName = name
                                          .contains(searchQuery.toUpperCase());
                                      bool matchesEmail = email
                                          .contains(searchQuery.toUpperCase());
                                      bool matchesBlock = block
                                          .contains(searchQuery.toUpperCase());
                                      if (!matchesName &&
                                          !matchesEmail &&
                                          !matchesBlock) return false;
                                    }

                                    if (selectedBlock != "ALL BLOCKS" &&
                                        !block.contains(
                                            selectedBlock.toUpperCase())) {
                                      return false;
                                    }

                                    if (selectedType != "ALL TYPES" &&
                                        type != selectedType.toUpperCase()) {
                                      return false;
                                    }

                                    return true;
                                  }).toList();

                                  if (filteredList.isEmpty) {
                                    return Center(
                                      child: Text(
                                          "No matching $activeSubTab homeowners."),
                                    );
                                  }

                                  return ListView.builder(
                                    padding: const EdgeInsets.all(8),
                                    itemCount: filteredList.length,
                                    itemBuilder: (context, index) {
                                      final res = filteredList[index];
                                      final displayName = _getDisplayName(res);
                                      final type = (res['type'] ?? "OWNER")
                                          .toString()
                                          .toUpperCase();

                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 8.0),
                                        child: _buildTableRow(
                                          context,
                                          res,
                                          displayName,
                                          res['blockLot'] ?? "N/A",
                                          type,
                                          res['mobileNumber'] ?? "N/A",
                                          res['email'] ?? "N/A",
                                          (res['status'] ?? "ACTIVE")
                                              .toString()
                                              .toUpperCase(),
                                          res['originalOwnerName'],
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(10),
                            color: Colors.grey[350],
                            child: const Center(
                              child: Text(
                                "END OF LIST",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black54,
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

  // ================= UI HELPERS =================

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.groups_outlined, size: 40, color: Colors.black),
              SizedBox(width: 12),
              Text(
                "HOMEOWNERS",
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
      children: const [
        Icon(Icons.notifications_none, size: 30),
        SizedBox(width: 20),
        Icon(Icons.account_circle_outlined, size: 36),
        SizedBox(width: 8),
        Text(
          "ADMIN",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ],
    );
  }

  Widget _buildControls(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          _buildSearchBar(),
          const SizedBox(width: 16),
          _buildDropdownFilter(
            value: selectedBlock,
            items: ["ALL BLOCKS", "B 1", "B 2", "B 16", "B 21", "B 25", "B 31"],
            onChanged: (val) => setState(() => selectedBlock = val!),
          ),
          const SizedBox(width: 10),
          _buildDropdownFilter(
            value: selectedType,
            items: ["ALL TYPES", "OWNER", "TENANT"],
            onChanged: (val) => setState(() => selectedType = val!),
          ),
          const SizedBox(width: 16),
          GestureDetector(
            onTap: () => setState(() => activeSubTab = "ACTIVE"),
            child:
                _buildStatusTab("ACTIVE", isActive: activeSubTab == "ACTIVE"),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => setState(() => activeSubTab = "ARCHIVED"),
            child: _buildStatusTab("ARCHIVED",
                isActive: activeSubTab == "ARCHIVED"),
          ),
          const Spacer(),
          Container(
            height: 40,
            child: Row(
              children: [
                // ✅ Print Button
                ElevatedButton.icon(
                  onPressed: _isPrinting ? null : _generatePDFReport,
                  icon: _isPrinting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.print, size: 18),
                  label: const Text(
                    "PRINT REPORT",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176F63),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                _buildAddResidentBtn(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      width: 250,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        border: Border.all(color: Colors.black54),
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        onChanged: (value) => setState(() => searchQuery = value),
        decoration: const InputDecoration(
          hintText: "SEARCH NAME/EMAIL",
          prefixIcon: Icon(Icons.search, size: 20),
          border: InputBorder.none,
          isDense: true,
          contentPadding: EdgeInsets.only(top: 8),
        ),
      ),
    );
  }

  Widget _buildDropdownFilter({
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black54),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          onChanged: onChanged,
          items: items
              .map((String val) => DropdownMenuItem(
                    value: val,
                    child: Text(val,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold)),
                  ))
              .toList(),
        ),
      ),
    );
  }

  Widget _buildAddResidentBtn(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ElevatedButton.icon(
        onPressed: () => showDialog(
          context: context,
          builder: (context) => const AddResidentDialog(),
        ).then((_) => _refreshData()),
        icon: const Icon(Icons.add_circle_outline,
            size: 20, color: Colors.black54),
        label: const Text(
          "ADD NEW RESIDENT",
          style: TextStyle(
              fontWeight: FontWeight.bold, color: Colors.black54, fontSize: 12),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[300],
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
          top: BorderSide(width: 1.5),
          bottom: BorderSide(width: 1.5),
        ),
      ),
      child: Row(
        children: const [
          Expanded(
              flex: 3,
              child: Text("NAME",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text("ADDRESS",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text("TYPE",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 3,
              child: Text("CONTACT NUMBER",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 3,
              child: Text("EMAIL",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text("STATUS",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text("ACTIONS",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
        ],
      ),
    );
  }

  Widget _buildTableRow(
    BuildContext context,
    dynamic res,
    String name,
    String address,
    String type,
    String contact,
    String email,
    String status,
    String? originalOwner,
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
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontWeight: FontWeight.w900, fontSize: 11)),
                if (type == "TENANT" &&
                    originalOwner != null &&
                    originalOwner.isNotEmpty)
                  Text("Owner: $originalOwner",
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 9, color: Colors.blue.shade700)),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(address,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11)),
          ),
          Expanded(
            flex: 2,
            child: Center(child: _getTypeChip(type)),
          ),
          Expanded(
            flex: 3,
            child: Text(contact,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11)),
          ),
          Expanded(
            flex: 3,
            child: Text(email,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11)),
          ),
          Expanded(
            flex: 2,
            child: Text(status,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: status == "ACTIVE" ? Colors.green : Colors.red,
                )),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                _buildActionBtn("VIEW",
                    onTap: () => _showViewDialog(context, res)),
                const SizedBox(height: 3),
                _buildActionBtn("EDIT", onTap: () async {
                  final result = await showDialog(
                    context: context,
                    builder: (context) => EditResidentDialog(resident: res),
                  );
                  if (result == true) _refreshData();
                }),
                const SizedBox(height: 3),
                _buildActionBtn(
                  activeSubTab == "ACTIVE" ? "ARCHIVE" : "RESTORE",
                  onTap: () async {
                    await ApiService.updateUserStatus(res['_id'],
                        activeSubTab == "ACTIVE" ? "archived" : "active");
                    _refreshData();
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, {required VoidCallback onTap}) {
    return SizedBox(
      width: 70,
      height: 22,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor:
              label == "ARCHIVE" ? Colors.red[900] : const Color(0xFF176F63),
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(label,
            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ================= IMPROVED VIEW DIALOG =================

  void _showViewDialog(BuildContext context, dynamic res) {
    final String? proofPath = res['proofOfResidencyPath'];
    final type = (res['type'] ?? 'OWNER').toString().toUpperCase();
    final isTenant = type == 'TENANT';
    final originalOwnerName = res['originalOwnerName'];
    final originalOwnerContact = res['originalOwnerContact'];
    final originalOwnerEmail = res['originalOwnerEmail'];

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

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Container(
          width: isTenant ? 600 : 500,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(20)),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: const Color(0xFF176F63).withOpacity(0.1),
                      child: const Icon(Icons.person,
                          color: Color(0xFF176F63), size: 35),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text((res['name'] ?? 'N/A').toString().toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 20, fontWeight: FontWeight.w900)),
                          Row(
                            children: [
                              Text(type,
                                  style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: isTenant
                                          ? Colors.orange.shade700
                                          : Colors.green.shade700)),
                              if (isTenant &&
                                  originalOwnerName != null &&
                                  originalOwnerName.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(left: 8),
                                  child: Text("(Tenant of $originalOwnerName)",
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.blue.shade700,
                                          fontWeight: FontWeight.w500)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close)),
                  ],
                ),
                const Divider(height: 32, thickness: 1.2),
                Row(
                  children: [
                    Expanded(
                        child: _infoColumn(Icons.location_on, "ADDRESS",
                            res['blockLot'] ?? 'N/A')),
                    Expanded(
                        child: _infoColumn(Icons.phone, "CONTACT",
                            res['mobileNumber'] ?? 'N/A')),
                  ],
                ),
                const SizedBox(height: 16),
                _infoColumn(
                    Icons.email, "EMAIL ADDRESS", res['email'] ?? 'N/A'),
                if (isTenant &&
                    originalOwnerName != null &&
                    originalOwnerName.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blue.shade200)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.home_work,
                              size: 18, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Text("ORIGINAL OWNER INFORMATION",
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.blue.shade700)),
                        ]),
                        const Divider(height: 16),
                        _infoColumn(
                            Icons.person, "OWNER NAME", originalOwnerName),
                        if (originalOwnerContact != null &&
                            originalOwnerContact.isNotEmpty)
                          _infoColumn(Icons.phone, "OWNER CONTACT",
                              originalOwnerContact),
                        if (originalOwnerEmail != null &&
                            originalOwnerEmail.isNotEmpty)
                          _infoColumn(
                              Icons.email, "OWNER EMAIL", originalOwnerEmail),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                const Text("PROOF OF RESIDENCY",
                    style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 0.5)),
                const SizedBox(height: 12),
                Container(
                  height: 250,
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300)),
                  child: displayUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(displayUrl,
                              fit: BoxFit.contain,
                              loadingBuilder: (context, child,
                                      loadingProgress) =>
                                  loadingProgress == null
                                      ? child
                                      : const Center(
                                          child: CircularProgressIndicator()),
                              errorBuilder: (context, error, stackTrace) =>
                                  _imagePlaceholder(
                                      Icons.broken_image, "Image not found")),
                        )
                      : _imagePlaceholder(
                          Icons.image_not_supported, "No proof uploaded"),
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
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text("CLOSE DETAILS",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoColumn(IconData icon, String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 14, color: const Color(0xFF176F63)),
          const SizedBox(width: 6),
          Text(label,
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey)),
        ]),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.black87)),
      ],
    );
  }

  Widget _imagePlaceholder(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 40, color: Colors.grey),
          const SizedBox(height: 8),
          Text(message,
              style: const TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildStatusTab(String text, {required bool isActive}) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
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
}
