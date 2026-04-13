import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'sidebar.dart';
import 'config.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? stats;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDashboardData();
  }

  Future<void> _fetchDashboardData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/dashboard/stats'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        setState(() {
          stats = jsonDecode(response.body);
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Dashboard Data Error: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF176F63)),
        ),
      );
    }

    final rData = stats?['reports'] ?? {};
    final pData = stats?['payments'] ?? {};
    final hData = stats?['homeowners'] ?? {};
    final bData = stats?['bookings'] ?? {};

    double reportTotal = (rData['total'] ?? 1).toDouble();

    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SideNav(activeRoute: '/dashboard'),
          Expanded(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _fetchDashboardData,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // --- ROW 1: REPORTS ---
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: _buildCard(
                                  title: "REPORTS",
                                  icon: Icons.warning_amber_rounded,
                                  child: Column(
                                    children: [
                                      _buildStatRow(
                                        "SUBMITTED",
                                        "${rData['submitted'] ?? 0}",
                                        Colors.blue,
                                      ),
                                      _buildStatRow(
                                        "IN PROGRESS",
                                        "${rData['inProgress'] ?? 0}",
                                        Colors.yellow,
                                      ),
                                      _buildStatRow(
                                        "COMPLETED",
                                        "${rData['completed'] ?? 0}",
                                        Colors.green,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 6,
                                child: _buildCard(
                                  title: "REPORTS CHART",
                                  child: Column(
                                    children: [
                                      _buildHorizontalBar(
                                        "Submitted",
                                        (rData['submitted'] ?? 0) / reportTotal,
                                        Colors.blue,
                                      ),
                                      _buildHorizontalBar(
                                        "In Progress",
                                        (rData['inProgress'] ?? 0) /
                                            reportTotal,
                                        Colors.yellow,
                                      ),
                                      _buildHorizontalBar(
                                        "Completed",
                                        (rData['completed'] ?? 0) / reportTotal,
                                        Colors.green,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // --- ROW 2: PAYMENTS ---
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: _buildCard(
                                  title: "PAYMENTS - (CURRENT)",
                                  icon: Icons.payment,
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: _buildPaymentStatBox(
                                          "WATERBILL",
                                          "${pData['waterPaid'] ?? 0}",
                                          "${pData['waterUnpaid'] ?? 0}",
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _buildPaymentStatBox(
                                          "MONTHLY DUES",
                                          "${pData['duesPaid'] ?? 0}",
                                          "${pData['duesUnpaid'] ?? 0}",
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 3,
                                child: _buildCard(
                                  title: "WATER CHART",
                                  child: _buildPieChart(
                                    pData['waterPaid'],
                                    pData['waterUnpaid'],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 3,
                                child: _buildCard(
                                  title: "DUES CHART",
                                  child: _buildPieChart(
                                    pData['duesPaid'],
                                    pData['duesUnpaid'],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // --- ROW 3: HOMEOWNERS ---
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 4,
                                child: _buildCard(
                                  title: "HOMEOWNERS",
                                  icon: Icons.group,
                                  child: Column(
                                    children: [
                                      _buildStatRow(
                                        "TOTAL RESIDENTS",
                                        "${hData['total'] ?? 0}",
                                        Colors.blue,
                                      ),
                                      _buildStatRow(
                                        "TOTAL HOUSEHOLD",
                                        "${hData['totalLots'] ?? 600}",
                                        Colors.green,
                                      ),
                                      _buildStatRow(
                                        "OCCUPIED HOUSEHOLD",
                                        "${hData['occupied'] ?? 0}",
                                        Colors.red,
                                      ),
                                      _buildStatRow(
                                        "VACANT HOUSEHOLD",
                                        "${hData['vacant'] ?? 0}",
                                        Colors.yellow,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                flex: 6,
                                child: _buildCard(
                                  title: "HOMEOWNERS CHART",
                                  child: SizedBox(
                                    height:
                                        170, // Increased height slightly for top labels
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        _buildVerticalBar(
                                          (hData['total'] ?? 0) /
                                              (hData['totalLots'] ?? 600),
                                          Colors.blue,
                                          "${hData['total'] ?? 0}",
                                        ),
                                        _buildVerticalBar(
                                          1.0,
                                          Colors.green,
                                          "${hData['totalLots'] ?? 600}",
                                        ),
                                        _buildVerticalBar(
                                          (hData['occupied'] ?? 0) /
                                              (hData['totalLots'] ?? 600),
                                          Colors.red,
                                          "${hData['occupied'] ?? 0}",
                                        ),
                                        _buildVerticalBar(
                                          (hData['vacant'] ?? 0) /
                                              (hData['totalLots'] ?? 600),
                                          Colors.yellow,
                                          "${hData['vacant'] ?? 0}",
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // --- ROW 4: FACILITY BOOKINGS ---
                          Center(
                            child: SizedBox(
                              width: 500,
                              child: _buildCard(
                                title: "FACILITY BOOKINGS",
                                icon: Icons.calendar_month,
                                child: Column(
                                  children: [
                                    const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          "FACILITY",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          "RESERVATIONS",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(),
                                    _buildBookingRow(
                                      Icons.sports_basketball,
                                      "COURT",
                                      "${bData['court'] ?? 0}",
                                    ),
                                    const SizedBox(height: 10),
                                    _buildBookingRow(
                                      Icons.house,
                                      "CLUB HOUSE",
                                      "${bData['clubhouse'] ?? 0}",
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 40),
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

  // --- UI HELPERS ---

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Row(
            children: [
              Icon(Icons.dashboard_outlined, size: 32),
              SizedBox(width: 12),
              Text(
                "DASHBOARD",
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.notifications_none, size: 30),
              const SizedBox(width: 20),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.account_circle_outlined, size: 28),
                    SizedBox(width: 8),
                    Text(
                      "ADMIN",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    IconData? icon,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.black12)),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20),
                  const SizedBox(width: 8),
                ],
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          Padding(padding: const EdgeInsets.all(16.0), child: child),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: color, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalBar(String label, double percentage, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Container(
            height: 24,
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade400),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (percentage.isNaN || percentage <= 0)
                  ? 0.05
                  : percentage.clamp(0.05, 1.0),
              child: Container(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalBar(
    double heightFactor,
    Color color,
    String labelValue,
  ) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          labelValue,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 45,
          height: (120 * heightFactor).clamp(8.0, 120.0),
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(4),
              topRight: Radius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(width: 45, height: 2, color: Colors.grey[300]),
      ],
    );
  }

  Widget _buildPaymentStatBox(String title, String paid, String unpaid) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF176F63),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          _buildWhiteStat("PAID:", paid),
          const SizedBox(height: 8),
          _buildWhiteStat("UNPAID:", unpaid),
        ],
      ),
    );
  }

  Widget _buildWhiteStat(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildPieChart(dynamic paid, dynamic unpaid) {
    double p = (double.tryParse(paid.toString()) ?? 0);
    double u = (double.tryParse(unpaid.toString()) ?? 0);
    double total = p + u;

    if (total == 0) {
      return Center(
        child: SizedBox(
          height: 100,
          width: 100,
          child: CircularProgressIndicator(
            value: 1.0,
            strokeWidth: 30,
            color: Colors.grey.shade300,
          ),
        ),
      );
    }

    double ratio = p / total;
    int percentage = (ratio * 100).round();

    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            height: 110,
            width: 110,
            child: CircularProgressIndicator(
              value: ratio,
              strokeWidth: 35,
              backgroundColor: Colors.redAccent,
              color: Colors.blue,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "$percentage%",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const Text(
                "PAID",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBookingRow(IconData icon, String facility, String count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          Icon(icon, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              facility,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Text(
            count,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ],
      ),
    );
  }
}
