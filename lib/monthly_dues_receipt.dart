import 'package:flutter/material.dart';

class MonthlyDuesReceiptDialog extends StatelessWidget {
  final Map<String, dynamic> billData;

  const MonthlyDuesReceiptDialog({super.key, required this.billData});

  @override
  Widget build(BuildContext context) {
    final String name = (billData['userName'] ?? "RESIDENT")
        .toString()
        .toUpperCase();
    final String month = (billData['month'] ?? "N/A").toString().toUpperCase();
    final double amount = (billData['amount'] ?? 0.0).toDouble();

    String dueDate = billData['dueDate'].toString();
    if (dueDate.contains('T')) {
      dueDate = dueDate.split('T')[0];
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 550,
        child: SingleChildScrollView(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 30.0,
                  vertical: 40.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // --- HEADER ---
                    Row(
                      children: [
                        Container(
                          width: 150,
                          height: 80,
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: const EdgeInsets.all(8),
                          child: Image.asset(
                            'lib/assets/fcapplogo.jpg',
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(Icons.receipt_long, size: 50),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: const [
                              Text(
                                "MONTHLY DUES",
                                style: TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                "FIESTA CASITAS SUBDIVISION",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                "BINANGONAN, RIZAL, 1940",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    // --- SECTION 1: ACCOUNT INFORMATION ---
                    _buildSectionHeader("BILL DETAILS"),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: _bodyDecoration(),
                      child: Column(
                        children: [
                          _buildRow("ACCOUNT NAME:", name),
                          _buildRow("BILLING MONTH:", month),
                          _buildRow("BILLING TYPE:", "ASSOCIATION DUES"),
                          _buildRow("DUE DATE:", dueDate),
                          _buildRow("STATUS:", "UNPAID", isBoldValue: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // --- SECTION 2: CHARGES BREAKDOWN ---
                    _buildSectionHeader("CHARGES BREAKDOWN"),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: _bodyDecoration(),
                      child: Column(
                        children: [
                          _buildRow(
                            "MONTHLY MAINTENANCE:",
                            "₱ ${amount.toStringAsFixed(2)}",
                          ),
                          _buildRow("SECURITY & CLEANING:", "INCLUDED"),
                          const Divider(color: Colors.black),
                          _buildRow(
                            "TOTAL CURRENT CHARGES:",
                            "₱ ${amount.toStringAsFixed(2)}",
                            isBoldValue: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),

                    // --- FOOTER ---
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black, width: 2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "TOTAL DUE: ₱ ${amount.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 15),
                    const Text(
                      "* Please keep this copy for your records.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                top: 5,
                right: 5,
                child: IconButton(
                  icon: const Icon(
                    Icons.cancel,
                    color: Color(0xFF176F63),
                    size: 30,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI HELPERS (Matching your Water Receipt) ---
  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        border: Border.all(color: Colors.black),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(8),
          topRight: Radius.circular(8),
        ),
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
      ),
    );
  }

  BoxDecoration _bodyDecoration() => const BoxDecoration(
    border: Border(
      left: BorderSide(color: Colors.black),
      right: BorderSide(color: Colors.black),
      bottom: BorderSide(color: Colors.black),
    ),
  );

  Widget _buildRow(String label, String value, {bool isBoldValue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBoldValue ? FontWeight.w900 : FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
