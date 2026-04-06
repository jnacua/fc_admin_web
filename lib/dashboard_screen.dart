import 'package:flutter/material.dart';
import 'sidebar.dart'; // Make sure this file exists in the same folder

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0), // Light grey background
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. CALL THE SIDEBAR MODULE
          // We keep this separate so you can just copy-paste this line 
          // to other screens (changing the activeRoute).
          const SideNav(activeRoute: '/dashboard'),

          // 2. DASHBOARD CONTENT (Everything else is defined below in this file)
          Expanded(
            child: Column(
              children: [
                _buildHeader(), // The Top Bar (Title + Admin Profile)
                Expanded(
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
                                    _buildStatRow("SUBMITTED", "25", Colors.blue),
                                    _buildStatRow("IN PROGRESS", "10", Colors.yellow),
                                    _buildStatRow("COMPLETED", "15", Colors.green),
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
                                    _buildHorizontalBar("Submitted", 0.8, Colors.blue),
                                    _buildHorizontalBar("In Progress", 0.4, Colors.yellow),
                                    _buildHorizontalBar("Completed", 0.6, Colors.green),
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
                                title: "PAYMENTS - (JANUARY)",
                                icon: Icons.payment,
                                child: Row(
                                  children: [
                                    Expanded(child: _buildPaymentStatBox("WATERBILL", "400", "200")),
                                    const SizedBox(width: 10),
                                    Expanded(child: _buildPaymentStatBox("MONTHLY DUES", "400", "200")),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 3,
                              child: _buildCard(
                                title: "WATERBILL CHART",
                                child: _buildPieChartMock(Colors.redAccent, Colors.blue),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 3,
                              child: _buildCard(
                                title: "MONTHLY DUES CHART",
                                child: _buildPieChartMock(Colors.redAccent, Colors.blue),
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
                                    _buildStatRow("TOTAL RESIDENTS", "525", Colors.blue),
                                    _buildStatRow("TOTAL HOUSEHOLD", "600", Colors.green),
                                    _buildStatRow("OCCUPIED HOUSEHOLD", "511", Colors.red),
                                    _buildStatRow("VACANT HOUSEHOLD", "89", Colors.yellow),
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
                                  height: 150,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      _buildVerticalBar(0.7, Colors.blue),
                                      _buildVerticalBar(0.9, Colors.green),
                                      _buildVerticalBar(0.8, Colors.red),
                                      _buildVerticalBar(0.2, Colors.yellow),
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
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text("FACILITY", style: TextStyle(fontWeight: FontWeight.bold)),
                                      Text("RESERVATIONS", style: TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  const Divider(),
                                  _buildBookingRow(Icons.sports_basketball, "COURT", "5"),
                                  const SizedBox(height: 10),
                                  _buildBookingRow(Icons.house, "CLUB HOUSE", "3"),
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
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =========================================================================
  // HELPER WIDGETS (Included in this file so you don't need extra files)
  // =========================================================================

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
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.account_circle_outlined, size: 28),
                    SizedBox(width: 8),
                    Text("ADMIN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required String title, IconData? icon, required Widget child}) {
    return Container(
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: Colors.black12)),
            ),
            child: Row(
              children: [
                if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: child,
          ),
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
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14))),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
          Text(label.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Container(
            height: 24,
            width: double.infinity,
            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400)),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: percentage,
              child: Container(color: color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalBar(double heightFactor, Color color) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(width: 45, height: 120 * heightFactor, color: color),
        const SizedBox(height: 8),
        Container(width: 45, height: 2, color: Colors.grey[300]),
      ],
    );
  }

  Widget _buildPaymentStatBox(String title, String paid, String unpaid) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF176F63),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 16),
          _buildWhiteStat("PAID\nHOUSEHOLD:", paid),
          const SizedBox(height: 12),
          _buildWhiteStat("UNPAID\nHOUSEHOLD:", unpaid),
        ],
      ),
    );
  }

  Widget _buildWhiteStat(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildPieChartMock(Color color1, Color color2) {
    return SizedBox(
      height: 140,
      width: 140,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(decoration: BoxDecoration(shape: BoxShape.circle, color: color2)),
          Align(
            alignment: Alignment.topLeft,
            child: Container(
              height: 70,
              width: 70,
              decoration: BoxDecoration(
                color: color1,
                borderRadius: const BorderRadius.only(topLeft: Radius.circular(70)),
              ),
            ),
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
          Expanded(child: Text(facility, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          Text(count, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        ],
      ),
    );
  }
}