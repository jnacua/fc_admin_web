import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'sidebar.dart';
import 'config.dart';

// ✅ PDF & Printing Imports
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// DATA MODEL expanded to handle Incidents, Audit Logs, and Panic Alerts
class Report {
  final String id;
  final String title;
  final String reporter;
  final String module; // "INCIDENT", "AUDIT", or "PANIC"
  final String date;
  final String status;
  final String description;
  final String location;
  final String? image;

  Report({
    required this.id,
    required this.title,
    required this.reporter,
    required this.module,
    required this.date,
    required this.status,
    required this.description,
    required this.location,
    this.image,
  });
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String activeModule = "ALL";
  String activeStatus = "ALL";
  List<Report> allReports = [];
  bool _isLoading = true;

  // ✅ Search Controller
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- 1. FETCH INCIDENTS, AUDIT TRAIL, AND PANIC ALERTS ---
  Future<void> _fetchAllData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final incidentUrl = Uri.parse('${AppConfig.apiUrl}/incidents');
      final auditUrl = Uri.parse('${AppConfig.apiUrl}/audit');
      final panicUrl = Uri.parse('${AppConfig.apiUrl}/panic/my-alerts');

      debugPrint("📡 [DEBUG] STARTING FETCH FROM: $panicUrl");

      final responses = await Future.wait([
        http.get(incidentUrl, headers: {
          "Authorization": "Bearer $token"
        }).timeout(const Duration(seconds: 10)),
        http.get(auditUrl, headers: {"Authorization": "Bearer $token"}).timeout(
            const Duration(seconds: 10)),
        http.get(panicUrl, headers: {"Authorization": "Bearer $token"}).timeout(
            const Duration(seconds: 10)),
      ]);

      List<Report> tempReports = [];

      // --- Parse Incidents (Index 0) ---
      if (responses[0].statusCode == 200) {
        final List<dynamic> incidentData = jsonDecode(responses[0].body);
        tempReports.addAll(
          incidentData.map((json) {
            String reporterName = json['userName'] ??
                (json['user'] is Map ? json['user']['name'] : "RESIDENT");
            return Report(
              id: json['_id'] ?? '',
              title: (json['category'] ?? 'General').toString().toUpperCase(),
              reporter: reporterName.toString().toUpperCase(),
              module: "INCIDENT",
              date: json['createdAt']?.toString().substring(0, 10) ?? "N/A",
              status:
                  (json['status'] ?? 'PENDING').toString().toUpperCase().trim(),
              description: json['description'] ?? '',
              location: json['location'] ?? 'N/A',
              image: json['incidentPhoto'],
            );
          }),
        );
      }

      // --- Parse Audit Trail (Index 1) - FIXED ---
      if (responses[1].statusCode == 200) {
        final data = jsonDecode(responses[1].body);
        // Handle both array response and paginated response
        final List<dynamic> auditData = data['logs'] ?? data;

        debugPrint("📊 Audit data count: ${auditData.length}");

        tempReports.addAll(
          auditData.map(
            (json) => Report(
              id: json['_id'] ?? '',
              title: (json['action'] ?? 'SYSTEM LOG').toString().toUpperCase(),
              reporter: (json['userName'] ?? json['adminName'] ?? 'SYSTEM')
                  .toString()
                  .toUpperCase(),
              module: "AUDIT",
              date: (json['timestamp'] ?? json['createdAt'])
                      ?.toString()
                      .substring(0, 10) ??
                  "N/A",
              status: "LOGGED",
              description: json['details'] ??
                  (json['action'] != null
                      ? "${json['action']} on ${json['entity']}"
                      : 'No extra details.'),
              location: json['entity']?.toString() ?? "SYSTEM",
              image: null,
            ),
          ),
        );
      }

      // --- Parse Panic Alerts (Index 2) ---
      if (responses[2].statusCode == 200) {
        final List<dynamic> panicData = jsonDecode(responses[2].body);
        debugPrint(
          "🟢 [DEBUG] PANIC API SUCCESS: Found ${panicData.length} items.",
        );

        for (var json in panicData) {
          try {
            String name = json['residentName'] ?? json['userName'] ?? "UNKNOWN";
            String rawStatus =
                (json['status'] ?? 'PENDING').toString().toUpperCase().trim();
            if (rawStatus == "DONE") rawStatus = "RESOLVED";

            tempReports.add(
              Report(
                id: json['_id'] ?? '',
                title: "EMERGENCY SOS",
                reporter: name.toUpperCase(),
                module: "PANIC",
                date: json['createdAt']?.toString().substring(0, 10) ?? "N/A",
                status: rawStatus,
                description: "Emergency signal broadcasted from mobile device.",
                location: json['houseNo'] ?? 'Unknown Location',
                image: null,
              ),
            );
          } catch (e) {
            debugPrint("⚠️ [DEBUG] Error parsing panic item: $e");
          }
        }
      }

      setState(() {
        tempReports.sort((a, b) => b.date.compareTo(a.date));
        allReports = tempReports;
        _isLoading = false;
      });

      debugPrint("✅ Total reports loaded: ${tempReports.length}");
    } catch (e) {
      debugPrint("❌ [DEBUG] GLOBAL FETCH ERROR: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. UPDATE INCIDENT STATUS ---
  Future<void> _updateStatus(String id, String newStatus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final url = Uri.parse('${AppConfig.apiUrl}/incidents/$id');
      final response = await http.patch(
        url,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"status": newStatus.toLowerCase()}),
      );

      if (response.statusCode == 200) {
        _fetchAllData();
      }
    } catch (e) {
      debugPrint("Update Error: $e");
    }
  }

  // --- 3. BULK PRINT SUMMARY LOGIC ---
  Future<void> _printSummaryReport(String moduleName) async {
    final pdf = pw.Document();

    final List<Report> reportList = allReports
        .where((r) => moduleName == "ALL" ? true : r.module == moduleName)
        .toList();

    if (reportList.isEmpty) return;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Header(
              level: 0,
              child: pw.Text(
                "FIESTA CASITAS - ${moduleName.toUpperCase()} SUMMARY REPORT",
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Text(
              "Generated on: ${DateTime.now().toString().substring(0, 16)}",
            ),
            pw.Text("Total Records: ${reportList.length}"),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              headers: ['TITLE', 'USER', 'DATE', 'STATUS', 'LOCATION'],
              data: reportList
                  .map(
                    (r) => [r.title, r.reporter, r.date, r.status, r.location],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.teal),
              cellAlignment: pw.Alignment.center,
              cellStyle: const pw.TextStyle(fontSize: 10),
            ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  // --- 4. PRINT SINGLE REPORT LOGIC ---
  Future<void> _printSingleReport(Report report) async {
    final pdf = pw.Document();

    pw.MemoryImage? imageProvider;
    if (report.image != null && report.image!.isNotEmpty) {
      try {
        final imgUrl = report.image!.startsWith('http')
            ? report.image!
            : '${AppConfig.baseUrl}/${report.image}';
        final response = await http.get(Uri.parse(imgUrl));
        if (response.statusCode == 200) {
          imageProvider = pw.MemoryImage(response.bodyBytes);
        }
      } catch (e) {
        debugPrint("Error loading image for PDF: $e");
      }
    }

    pdf.addPage(
      pw.Page(
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Text(
                  "FIESTA CASITAS - OFFICIAL REPORT",
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text("Module: ${report.module}"),
              pw.Text("Title: ${report.title}"),
              pw.Text("Reporter: ${report.reporter}"),
              pw.Text("Date: ${report.date}"),
              pw.Text("Location: ${report.location}"),
              pw.Text("Status: ${report.status}"),
              pw.Divider(),
              pw.Text(
                "Description:",
                style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(report.description),
              pw.SizedBox(height: 20),
              if (imageProvider != null)
                pw.Column(
                  children: [
                    pw.Text(
                      "Attached Proof:",
                      style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                    ),
                    pw.SizedBox(height: 10),
                    pw.Image(imageProvider, height: 300),
                  ],
                ),
              pw.Spacer(),
              pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text("Generated on: ${DateTime.now().toString()}"),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  // --- 5. SHOW DETAILS DIALOG ---
  void _showReportDetails(Report report) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              report.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            IconButton(
              icon: const Icon(Icons.print, color: Color(0xFF176F63)),
              onPressed: () => _printSingleReport(report),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _detailRow("Type:", report.module),
              _detailRow("User:", report.reporter),
              _detailRow("Date:", report.date),
              _detailRow("Location:", report.location),
              _detailRow("Status:", report.status),
              const Divider(),
              const Text(
                "CONTENT:",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              const SizedBox(height: 8),
              Text(report.description),
              if (report.image != null && report.image!.isNotEmpty) ...[
                const SizedBox(height: 15),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    report.image!.startsWith('http')
                        ? report.image!
                        : '${AppConfig.baseUrl}/${report.image}',
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (c, e, s) =>
                        const Text("No image proof available."),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () => _printSingleReport(report),
            icon: const Icon(Icons.print, size: 16),
            label: const Text("PRINT PDF"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blueGrey),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CLOSE"),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(String l, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Text("$l ", style: const TextStyle(fontWeight: FontWeight.bold)),
            Expanded(child: Text(v)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        children: [
          const SideNav(activeRoute: '/reports'),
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
                          _buildFilterControls(),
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
                                      onRefresh: _fetchAllData,
                                      child: ListView(
                                        padding: const EdgeInsets.all(8),
                                        children: _buildListContent(),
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

  List<Widget> _buildListContent() {
    final filtered = allReports.where((report) {
      // ✅ Search logic
      bool matchesSearch = report.title
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          report.reporter.toLowerCase().contains(_searchQuery.toLowerCase());

      bool matchesModule =
          (activeModule == "ALL") || (report.module == activeModule);

      bool matchesStatus = true;
      if (activeStatus != "ALL") {
        matchesStatus = report.status.trim().toUpperCase() ==
            activeStatus.trim().toUpperCase();
      }
      return matchesSearch && matchesModule && matchesStatus;
    }).toList();

    if (filtered.isEmpty) {
      return [
        Center(
          child: Padding(
            padding: const EdgeInsets.all(50),
            child: Text(
              "NO DATA MATCHES FILTERS (${allReports.length} TOTAL ITEMS LOADED)",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ];
    }

    return [
      ...filtered.map(
        (report) => Padding(
          padding: const EdgeInsets.only(bottom: 8.0),
          child: _buildTableRow(report),
        ),
      ),
      const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Text("END OF LIST", style: TextStyle(color: Colors.grey)),
        ),
      ),
    ];
  }

  Widget _buildTableRow(Report report) {
    String normalizedStatus = report.status.trim().toUpperCase();
    bool isPending = normalizedStatus == "PENDING";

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
            child: Text(
              report.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              report.reporter,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              report.module,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: report.module == "AUDIT"
                    ? Colors.blue
                    : (report.module == "PANIC" ? Colors.red : Colors.black),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              report.date,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              normalizedStatus,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11,
                color: (normalizedStatus == "RESOLVED" ||
                        normalizedStatus == "LOGGED")
                    ? Colors.green
                    : Colors.orange,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionBtn("VIEW", () => _showReportDetails(report)),
                if (report.module == "INCIDENT" && isPending) ...[
                  const SizedBox(width: 4),
                  _buildActionBtn(
                    "DONE",
                    () => _updateStatus(report.id, "resolved"),
                    color: Colors.green,
                  ),
                ],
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
    return SizedBox(
      width: 50,
      height: 22,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          label,
          style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold),
        ),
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
              Icon(Icons.assessment_outlined, size: 40),
              SizedBox(width: 12),
              Text(
                "REPORTS & AUDIT",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          Row(
            children: [
              if (activeModule != "ALL")
                ElevatedButton.icon(
                  onPressed: () => _printSummaryReport(activeModule),
                  icon: const Icon(Icons.summarize, size: 18),
                  label: Text("PRINT $activeModule SUMMARY"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF176F63),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                ),
              const SizedBox(width: 15),
              IconButton(
                icon: const Icon(Icons.refresh, size: 30),
                onPressed: _fetchAllData,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilterControls() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(
                width: 300,
                height: 40,
                child: Center(
                  child: Text(
                    "SEARCH FILTERS",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                      color: Colors.grey,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              _buildModuleTab("ALL"),
              const SizedBox(width: 8),
              _buildModuleTab("INCIDENT"),
              const SizedBox(width: 8),
              _buildModuleTab("PANIC"),
              const SizedBox(width: 8),
              _buildModuleTab("AUDIT"),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              // ✅ FIXED SEARCH BAR
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: "SEARCH TITLE OR USER...",
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),

              // ✅ HIDE PENDING/RESOLVED IF MODULE IS AUDIT
              if (activeModule != "AUDIT") ...[
                Expanded(child: _buildStatusTab("ALL")),
                const SizedBox(width: 10),
                Expanded(child: _buildStatusTab("PENDING")),
                const SizedBox(width: 10),
                Expanded(child: _buildStatusTab("RESOLVED")),
              ] else
                const Expanded(flex: 3, child: SizedBox()),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildModuleTab(String label) {
    bool isActive = activeModule == label;
    return InkWell(
      onTap: () {
        setState(() {
          activeModule = label;
          // ✅ Reset status filter if switched to Audit
          if (label == "AUDIT") activeStatus = "ALL";
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildStatusTab(String label) {
    bool isActive = activeStatus == label;
    return InkWell(
      onTap: () => setState(() => activeStatus = label),
      child: Container(
        height: 35,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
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
            child: Text(
              "TITLE / ACTION",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "USER",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "MODULE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "DATE",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "STATUS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTIONS",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
