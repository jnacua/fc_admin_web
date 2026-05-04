import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'sidebar.dart';
import 'payments_screen.dart';
import 'monthly_dues_screen.dart';
import 'generate_waterbill.dart';
import 'services/api_service.dart';
import 'waterbill_receipt.dart';
import 'config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class WaterBillScreen extends StatefulWidget {
  const WaterBillScreen({super.key});

  @override
  State<WaterBillScreen> createState() => _WaterBillScreenState();
}

class _WaterBillScreenState extends State<WaterBillScreen> {
  List<dynamic> residents = [];
  List<dynamic> allWaterBills = [];
  List<dynamic> filteredBills = [];
  bool isLoading = true;
  String currentStatusFilter = "ALL";
  String currentMonthFilter = "ALL MONTHS";

  final TextEditingController _searchController = TextEditingController();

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
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => isLoading = true);
    try {
      final results = await Future.wait([
        ApiService.fetchAllUsers(),
        ApiService.fetchAllPayments(),
      ]);
      if (!mounted) return;
      setState(() {
        residents = results[0];
        allWaterBills = (results[1] as List).where((bill) {
          final type = bill['type'].toString().toUpperCase();
          return type.contains('WATER') || type == 'MW';
        }).toList();
        _applyFilters();
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      filteredBills = allWaterBills.where((bill) {
        bool matchesStatus = (currentStatusFilter == "ALL") ||
            (bill['status'].toString().toUpperCase() ==
                currentStatusFilter.toUpperCase());
        bool matchesMonth = (currentMonthFilter == "ALL MONTHS") ||
            (bill['month'].toString().toUpperCase() ==
                currentMonthFilter.toUpperCase());
        bool matchesSearch = bill['userName'].toString().toLowerCase().contains(
              _searchController.text.toLowerCase(),
            );
        return matchesStatus && matchesMonth && matchesSearch;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryTeal = const Color(0xFF176F63);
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
                                GestureDetector(
                                  onTap: () => Navigator.pushReplacement(
                                    context,
                                    _noAnimationRoute(const PaymentsScreen()),
                                  ),
                                  child: _buildTabButton(
                                    "ALL",
                                    isActive: false,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                _buildTabButton("WATER BILL", isActive: true),
                                const SizedBox(width: 5),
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
                                // ✅ Removed Rate Input as it is now in Settings
                                _buildGenerateWaterBtn(),
                              ],
                            ),
                          ),
                          _buildSummaryBox(),
                          const SizedBox(height: 16),
                          _buildTableHeaders(),
                          Expanded(
                            child: Container(
                              color: Colors.grey[350],
                              child: isLoading
                                  ? Center(
                                      child: CircularProgressIndicator(
                                        color: primaryTeal,
                                      ),
                                    )
                                  : filteredBills.isEmpty
                                      ? const Center(
                                          child: Text(
                                            "NO WATER BILLS FOUND",
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : ListView.builder(
                                          padding: const EdgeInsets.all(8),
                                          itemCount: filteredBills.length,
                                          itemBuilder: (context, index) {
                                            final bill = filteredBills[index];
                                            final bool isPaid = bill['status']
                                                    .toString()
                                                    .toUpperCase() ==
                                                "PAID";
                                            return Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 8.0,
                                              ),
                                              child: _buildRow(bill, isPaid),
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

  // --- UI COMPONENTS ---

  Widget _buildHeader() => Container(
        color: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: const [
                Icon(Icons.opacity, size: 30, color: Colors.blue),
                SizedBox(width: 10),
                Text(
                  "WATER BILLS",
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            IconButton(onPressed: _loadData, icon: const Icon(Icons.refresh)),
          ],
        ),
      );

  Widget _buildSearchBar() => Expanded(
        flex: 2,
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            border: Border.all(color: Colors.black54),
            borderRadius: BorderRadius.circular(4),
          ),
          child: TextField(
            controller: _searchController,
            onChanged: (val) => _applyFilters(),
            decoration: const InputDecoration(
              hintText: "SEARCH HOUSEHOLD",
              hintStyle: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
              prefixIcon: Icon(Icons.search, size: 18),
              border: InputBorder.none,
            ),
          ),
        ),
      );

  Widget _buildMonthDropdown() => Container(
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
            onChanged: (val) {
              setState(() => currentMonthFilter = val!);
              _applyFilters();
            },
            items: months
                .map(
                  (m) =>
                      DropdownMenuItem(value: m, child: Text(m.toUpperCase())),
                )
                .toList(),
          ),
        ),
      );

  Widget _buildTabButton(String label, {required bool isActive}) => Container(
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

  Widget _buildSummaryBox() {
    double total = filteredBills.fold(
      0,
      (sum, item) => sum + (item['amount'] ?? 0),
    );
    double paid = filteredBills
        .where((b) => b['status'].toString().toUpperCase() == "PAID")
        .fold(0, (sum, item) => sum + (item['amount'] ?? 0));
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black),
        color: Colors.white,
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "TOTAL WATER REVENUE: ₱ ${total.toStringAsFixed(2)}",
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
              Text(
                "TOTAL COLLECTED: ₱ ${paid.toStringAsFixed(2)}",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: Color(0xFF176F63),
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() => currentStatusFilter = "ALL");
                  _applyFilters();
                },
                child: _buildMiniFilter("ALL", currentStatusFilter == "ALL"),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () {
                  setState(() => currentStatusFilter = "PAID");
                  _applyFilters();
                },
                child: _buildMiniFilter("PAID", currentStatusFilter == "PAID"),
              ),
              const SizedBox(height: 2),
              GestureDetector(
                onTap: () {
                  setState(() => currentStatusFilter = "UNPAID");
                  _applyFilters();
                },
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

  Widget _buildMiniFilter(String text, bool active) => Container(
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

  Widget _buildTableHeaders() => Container(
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

  Widget _buildRow(dynamic bill, bool isPaid) {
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
              bill['userName'].toString().toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 1,
            child: const Text(
              "MW",
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              "₱ ${bill['amount']}",
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              isPaid ? "₱ ${bill['amount']}" : "-",
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              bill['status'].toString().toUpperCase(),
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
              bill['month'].toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              bill['transactionNo']?.toString() ?? "N/A",
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 8),
            ),
          ),
          Expanded(
            flex: 2,
            child: Column(
              children: [
                _buildActionBtn("VIEW", () {
                  showDialog(
                    context: context,
                    builder: (context) =>
                        WaterBillReceiptDialog(billData: bill),
                  );
                }),
                const SizedBox(height: 2),
                if (isPaid)
                  _buildActionBtn("ARCHIVE", () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text("Archive Record"),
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
                                bill['_id'],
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
                                _loadData(); // Refresh the list
                              }
                            },
                            child: const Text(
                              "ARCHIVE",
                              style: TextStyle(color: Colors.red),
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

  Widget _buildActionBtn(String label, VoidCallback onTap) => GestureDetector(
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

  Widget _buildGenerateWaterBtn() => ElevatedButton.icon(
        onPressed: () async {
          final residentsList = await ApiService.fetchAllUsers();
          if (!mounted) return;

          // ✅ Now simply opens the dialog without passing a static rate.
          // The Dialog itself will fetch the live rate from SharedPreferences.
          final result = await showDialog(
            context: context,
            builder: (context) => GenerateWaterBillDialog(
              residents: residentsList,
              waterRate: 25.0, // Default fallback if storage is empty
            ),
          );
          if (result == true) _loadData();
        },
        icon: const Icon(Icons.water_drop, size: 16, color: Colors.white),
        label: const Text(
          "GENERATE WATER",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF176F63),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
      );

  PageRouteBuilder _noAnimationRoute(Widget screen) => PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      );
}
