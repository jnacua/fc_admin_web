import 'package:flutter/material.dart';
import 'sidebar.dart';
import 'waterbill_screen.dart';
import 'monthly_dues_screen.dart';
import 'services/api_service.dart';
import 'generate_waterbill.dart';
import 'generate_md.dart';

// ✅ Imports for the receipt dialogs
import 'waterbill_receipt.dart';
import 'monthly_dues_receipt.dart';

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  List<dynamic> allPayments = [];
  bool isLoading = true;
  String currentStatusFilter = "ALL";
  String currentMonthFilter = "ALL MONTHS";
  String searchQuery = ""; // ✅ State for search query

  final List<String> months = [
    "ALL MONTHS",
    "January",
    "February",
    "March",
    "April",
    "May",
    "June",
    "July",
    "August",
    "September",
    "October",
    "November",
    "December",
  ];

  @override
  void initState() {
    super.initState();
    _fetchPayments();
  }

  Future<void> _fetchPayments() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final data = await ApiService.fetchAllPayments();
      if (!mounted) return; // Safety check
      setState(() {
        allPayments = data;
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading payments: $e");
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Map<String, double> _calculateStats() {
    double waterTotal = 0;
    double waterPaid = 0;
    double duesTotal = 0;
    double duesPaid = 0;

    for (var p in allPayments) {
      if (currentMonthFilter != "ALL MONTHS" &&
          p['month'].toString().toUpperCase() !=
              currentMonthFilter.toUpperCase())
        continue;

      double amt = (p['amount'] ?? 0).toDouble();
      String type = p['type'].toString().toLowerCase();

      if (type.contains('water')) {
        waterTotal += amt;
        if (p['status'].toString().toUpperCase() == 'PAID') waterPaid += amt;
      } else if (type.contains('dues')) {
        duesTotal += amt;
        if (p['status'].toString().toUpperCase() == 'PAID') duesPaid += amt;
      }
    }
    return {
      "waterTotal": waterTotal,
      "waterPaid": waterPaid,
      "duesTotal": duesTotal,
      "duesPaid": duesPaid,
    };
  }

  @override
  Widget build(BuildContext context) {
    final stats = _calculateStats();

    // ✅ Filter logic combining Status, Month, and Search Query
    final filteredList = allPayments.where((p) {
      bool matchesStatus =
          (currentStatusFilter == "ALL") ||
          (p['status'].toString().toUpperCase() == currentStatusFilter);
      bool matchesMonth =
          (currentMonthFilter == "ALL MONTHS") ||
          (p['month'].toString().toUpperCase() ==
              currentMonthFilter.toUpperCase());
      bool matchesSearch = (p['userName'] ?? "")
          .toString()
          .toLowerCase()
          .contains(searchQuery.toLowerCase());

      return matchesStatus && matchesMonth && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/payments'),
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
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Row(
                              children: [
                                _buildSearchBar(),
                                const SizedBox(width: 15),
                                _buildMonthDropdown(),
                                const SizedBox(width: 10),
                                _buildTabButton("ALL", isActive: true),
                                const SizedBox(width: 10),
                                GestureDetector(
                                  onTap: () => Navigator.pushReplacement(
                                    context,
                                    _noAnimationRoute(const WaterBillScreen()),
                                  ),
                                  child: _buildTabButton(
                                    "WATER BILL",
                                    isActive: false,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                GestureDetector(
                                  onTap: () => Navigator.pushReplacement(
                                    context,
                                    _noAnimationRoute(
                                      const MonthlyDuesScreen(),
                                    ),
                                  ),
                                  child: _buildTabButton(
                                    "MONTHLY DUES",
                                    isActive: false,
                                  ),
                                ),
                                const Spacer(),
                              ],
                            ),
                          ),
                          _buildSummaryBox(stats),
                          const SizedBox(height: 16),
                          _buildTableHeaders(),
                          Expanded(
                            child: Container(
                              color: Colors.grey[350],
                              child: isLoading
                                  ? const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF176F63),
                                      ),
                                    )
                                  : filteredList.isEmpty
                                  ? const Center(
                                      child: Text(
                                        "NO RECORDS FOUND",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.all(8),
                                      itemCount: filteredList.length,
                                      itemBuilder: (context, index) {
                                        final p = filteredList[index];
                                        final bool isPaid =
                                            p['status']
                                                .toString()
                                                .toUpperCase() ==
                                            "PAID";
                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 8.0,
                                          ),
                                          child: _buildRow(
                                            p, // ✅ Pass the raw data object
                                            (p['userName'] ?? "UNKNOWN")
                                                .toString()
                                                .toUpperCase(),
                                            p['type']
                                                    .toString()
                                                    .toLowerCase()
                                                    .contains("water")
                                                ? "MW"
                                                : "MD",
                                            "₱ ${p['amount']}",
                                            isPaid ? "₱ ${p['amount']}" : "-",
                                            p['status']
                                                .toString()
                                                .toUpperCase(),
                                            p['month'].toString(),
                                            p['transactionNo']?.toString() ??
                                                "N/A",
                                            isPaid,
                                          ),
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

  // --- HELPER WIDGETS ---
  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.payments_outlined, size: 30),
              SizedBox(width: 10),
              Text(
                "PAYMENTS",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          IconButton(
            onPressed: _fetchPayments,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthDropdown() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        border: Border.all(color: Colors.black54),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentMonthFilter,
          icon: const Icon(
            Icons.calendar_month,
            size: 16,
            color: Color(0xFF176F63),
          ),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.black,
            fontSize: 12,
          ),
          onChanged: (val) => setState(() => currentMonthFilter = val!),
          items: months
              .map(
                (m) => DropdownMenuItem(value: m, child: Text(m.toUpperCase())),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Expanded(
      flex: 2,
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          border: Border.all(color: Colors.black54),
          borderRadius: BorderRadius.circular(4),
        ),
        child: TextField(
          onChanged: (val) {
            setState(() {
              searchQuery = val;
            });
          },
          decoration: const InputDecoration(
            hintText: "SEARCH HOUSEHOLD",
            hintStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
            prefixIcon: Icon(Icons.search, size: 18),
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(String label, {required bool isActive}) {
    return Container(
      height: 35,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFF176F63) : Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? Colors.white : Colors.grey[700],
          fontWeight: FontWeight.bold,
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildSummaryBox(Map<String, double> stats) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
        color: Colors.white,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TOTAL WATERBILL: ₱ ${stats['waterTotal']?.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                Text(
                  "TOTAL PAID: ₱ ${stats['waterPaid']?.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: Color(0xFF176F63),
                  ),
                ),
              ],
            ),
          ),
          Container(width: 1, height: 35, color: Colors.black),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TOTAL MONTHLY DUES: ₱ ${stats['duesTotal']?.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
                Text(
                  "TOTAL PAID: ₱ ${stats['duesPaid']?.toStringAsFixed(2)}",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: Color(0xFF176F63),
                  ),
                ),
              ],
            ),
          ),
          Column(
            children: [
              GestureDetector(
                onTap: () => setState(() => currentStatusFilter = "ALL"),
                child: _buildMiniFilter("ALL", currentStatusFilter == "ALL"),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () => setState(() => currentStatusFilter = "PAID"),
                child: _buildMiniFilter("PAID", currentStatusFilter == "PAID"),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () => setState(() => currentStatusFilter = "UNPAID"),
                child: _buildMiniFilter(
                  "UNPAID",
                  currentStatusFilter == "UNPAID",
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMiniFilter(String text, bool active) {
    return Container(
      width: 55,
      height: 16,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? const Color(0xFF176F63) : Colors.grey[400],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildTableHeaders() {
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
              "HOUSEHOLD NAME",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              "TYPE",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "TOTAL BILL",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "TOTAL PAID",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "STATUS",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "MONTH",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "TRANS. NO",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "ACTIONS",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    dynamic rawData, // ✅ Full object for View/Archive
    String name,
    String type,
    String bill,
    String paid,
    String status,
    String month,
    String method,
    bool isPaid,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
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
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              type,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              bill,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              paid,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              status,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 9,
                color: isPaid ? Colors.green : Colors.red,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              month,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              method,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 8),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                // ✅ VIEW Button
                _buildActionBtn("VIEW", () {
                  if (type == "MW") {
                    showDialog(
                      context: context,
                      builder: (context) =>
                          WaterBillReceiptDialog(billData: rawData),
                    );
                  } else {
                    showDialog(
                      context: context,
                      builder: (context) =>
                          MonthlyDuesReceiptDialog(billData: rawData),
                    );
                  }
                }),
                const SizedBox(height: 2),
                // ✅ Functional ARCHIVE Button with Confirmation
                if (isPaid)
                  _buildActionBtn("ARCHIVE", () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text(
                          "Archive Record",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        content: const Text(
                          "Are you sure you want to remove this record from the active list?",
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text(
                              "CANCEL",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                          TextButton(
                            onPressed: () async {
                              Navigator.pop(ctx);
                              bool success = await ApiService.archiveBill(
                                rawData['_id'],
                              );
                              if (success) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      "Record archived successfully!",
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                                _fetchPayments(); // ✅ Refresh the list
                              }
                            },
                            child: const Text(
                              "ARCHIVE",
                              style: TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 65,
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          color: const Color(0xFF176F63),
          borderRadius: BorderRadius.circular(4),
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

  PageRouteBuilder _noAnimationRoute(Widget screen) => PageRouteBuilder(
    pageBuilder: (_, __, ___) => screen,
    transitionDuration: Duration.zero,
    reverseTransitionDuration: Duration.zero,
  );
}
