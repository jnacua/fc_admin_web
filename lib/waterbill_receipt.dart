import 'package:flutter/material.dart';

class WaterBillReceiptDialog extends StatelessWidget {
  final Map<String, dynamic> billData;

  // ✅ Constructor to receive the actual bill data from the generator
  const WaterBillReceiptDialog({super.key, required this.billData});

  @override
  Widget build(BuildContext context) {
    // --- DYNAMIC CALCULATIONS ---
    // Extract data from the billData map provided by the generator dialog
    final String name = (billData['userName'] ?? "RESIDENT")
        .toString()
        .toUpperCase();
    final String month = (billData['month'] ?? "N/A").toString().toUpperCase();

    final double prev = (billData['prevReading'] ?? 0.0).toDouble();
    final double curr = (billData['currReading'] ?? 0.0).toDouble();
    final double consumption = curr - prev;
    final double rate = (billData['ratePerCubic'] ?? 25.0).toDouble();
    final double maintenanceFee = 50.0;

    // Calculate total precisely
    final double consumptionFee = consumption * rate;
    final double totalAmount = consumptionFee + maintenanceFee;

    // Formatting date (removing time part if ISO string)
    String dueDate = billData['dueDate'].toString();
    if (dueDate.contains('T')) {
      dueDate = dueDate.split('T')[0];
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(20),
      child: SizedBox(
        width: 550, // Fixed width to look like a paper receipt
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
                    // --- HEADER (Logo + Address) ---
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
                                "WATER BILL",
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 8),
                              Text(
                                "FIESTA CASITAS SUBDIVISION, BRGY. TATALA",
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
                    _buildSectionHeader("ACCOUNT INFORMATION"),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: _bodyDecoration(),
                      child: Column(
                        children: [
                          _buildRow("ACCOUNT NAME:", name),
                          _buildRow("BILLING MONTH:", month),
                          _buildRow("BILLING TYPE:", "WATER SERVICE"),
                          _buildRow(
                            "TOTAL AMOUNT DUE:",
                            "₱ ${totalAmount.toStringAsFixed(2)}",
                            isBoldValue: true,
                          ),
                          _buildRow("DUE DATE:", dueDate),
                          _buildRow("STATUS:", "UNPAID"),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // --- SECTION 2: PREVIOUS BILLING ---
                    _buildSectionHeader("BILLING SUMMARY"),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: _bodyDecoration(),
                      child: Column(
                        children: [
                          _buildRow(
                            "MAINTENANCE FEE (FIXED):",
                            "₱ ${maintenanceFee.toStringAsFixed(2)}",
                          ),
                          _buildRow(
                            "RATE PER CUBIC (m³):",
                            "₱ ${rate.toStringAsFixed(2)}",
                          ),
                          _buildRow(
                            "PREVIOUS READING:",
                            "${prev.toStringAsFixed(0)} m³",
                          ),
                          _buildRow(
                            "PRESENT READING:",
                            "${curr.toStringAsFixed(0)} m³",
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // --- SECTION 3: CURRENT BILLING (Grid) ---
                    _buildSectionHeader("CURRENT BILLING DETAILS"),
                    Container(
                      decoration: _bodyDecoration(),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Column 1: Water Reading
                            Expanded(
                              flex: 4,
                              child: Column(
                                children: [
                                  _buildTableHeader("WATER READING"),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      children: [
                                        _buildSmallRow(
                                          "PREV READING(m³)",
                                          prev.toStringAsFixed(0),
                                        ),
                                        _buildSmallRow(
                                          "PRES READING(m³)",
                                          curr.toStringAsFixed(0),
                                        ),
                                        _buildSmallRow(
                                          "TOTAL CONSUMPTION",
                                          "${consumption.toStringAsFixed(0)} m³",
                                        ),
                                        const SizedBox(height: 8),
                                        _buildSmallRow(
                                          "CONS. FEE (m³ x Rate)",
                                          "₱ ${consumptionFee.toStringAsFixed(2)}",
                                        ),
                                        const SizedBox(height: 12),
                                        const Divider(
                                          color: Colors.black,
                                          height: 1,
                                        ),
                                        const SizedBox(height: 4),
                                        _buildSmallRow(
                                          "SUB-TOTAL",
                                          "₱ ${consumptionFee.toStringAsFixed(2)}",
                                          isBold: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const VerticalDivider(
                              width: 1,
                              color: Colors.black,
                            ),

                            // Column 2: Charges
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  _buildTableHeader("CHARGES"),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          "MAINTENANCE FEE",
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "₱ ${maintenanceFee.toStringAsFixed(2)}",
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const VerticalDivider(
                              width: 1,
                              color: Colors.black,
                            ),

                            // Column 3: Less
                            Expanded(
                              flex: 3,
                              child: Column(
                                children: [
                                  _buildTableHeader("LESS"),
                                  Padding(
                                    padding: const EdgeInsets.all(8.0),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: const [
                                        Text(
                                          "ADVANCE PAYMENT",
                                          style: TextStyle(
                                            fontSize: 8,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          "₱ 0.00",
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // --- FOOTER: AMOUNT DUE ---
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          "AMOUNT DUE: ₱ ${totalAmount.toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "* Please present this receipt when paying at the office.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

              // CLOSE BUTTON (X)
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

  // --- HELPER WIDGETS ---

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

  BoxDecoration _bodyDecoration() {
    return const BoxDecoration(
      border: Border(
        left: BorderSide(color: Colors.black),
        right: BorderSide(color: Colors.black),
        bottom: BorderSide(color: Colors.black),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBoldValue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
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

  Widget _buildTableHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.black)),
      ),
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
      ),
    );
  }

  Widget _buildSmallRow(String label, String value, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 9),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: isBold ? FontWeight.w900 : FontWeight.bold,
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }
}
