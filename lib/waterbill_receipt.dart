import 'package:flutter/material.dart';

class WaterBillReceiptDialog extends StatelessWidget {
  final Map<String, dynamic> billData;

  const WaterBillReceiptDialog({super.key, required this.billData});

  @override
  Widget build(BuildContext context) {
    // Calculations
    final String name =
        (billData['userName'] ?? "RESIDENT").toString().toUpperCase();
    final String month = (billData['month'] ?? "N/A").toString().toUpperCase();

    final double prev = (billData['prevReading'] ?? 0.0).toDouble();
    final double curr = (billData['currReading'] ?? 0.0).toDouble();
    final double consumption = curr - prev;
    final double rate = (billData['ratePerCubic'] ?? 25.0).toDouble();

    // Updated calculations: 30% environmental fee, no sewer fee
    final double waterCharge = consumption * rate;
    final double basicServiceCharge = 50.00;
    final double environmentalFee = waterCharge * 0.30;
    final double subtotal = waterCharge + basicServiceCharge + environmentalFee;
    final double vat = subtotal * 0.12;
    final double totalAmount = subtotal + vat;

    final String status =
        (billData['status'] ?? "UNPAID").toString().toUpperCase();
    final bool isPaid = status == "PAID";

    String dueDate = billData['dueDate'].toString();
    if (dueDate.contains('T')) {
      dueDate = dueDate.split('T')[0];
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        width: 480,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Gradient Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF176F63), Color(0xFF0E4D44)],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(32),
                  topRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  // Close button
                  Align(
                    alignment: Alignment.topRight,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.close,
                            color: Colors.white, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Logo and Title
                  Container(
                    width: 70,
                    height: 70,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'lib/assets/fcapplogo.jpg',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                          Icons.water_drop,
                          size: 40,
                          color: Color(0xFF176F63)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    "WATER BILL",
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "Fiesta Casitas Subdivision",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.9),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    // Status Badge
                    Container(
                      margin: const EdgeInsets.only(bottom: 20),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isPaid
                              ? [Colors.green.shade400, Colors.green.shade700]
                              : [Colors.orange.shade400, Colors.red.shade600],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: (isPaid ? Colors.green : Colors.orange)
                                .withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPaid
                                ? Icons.check_circle
                                : Icons.warning_amber_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            status,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Resident Card
                    _buildCard(
                      title: "RESIDENT INFORMATION",
                      icon: Icons.person_outline,
                      children: [
                        _infoRow(Icons.person, "Account Name", name),
                        const SizedBox(height: 12),
                        _infoRow(Icons.calendar_today, "Billing Period", month),
                        const SizedBox(height: 12),
                        _infoRow(Icons.event, "Due Date", dueDate),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Meter Reading Card
                    _buildCard(
                      title: "METER READING",
                      icon: Icons.speed_outlined,
                      children: [
                        _readingRow(
                            "Previous Reading",
                            "${prev.toStringAsFixed(0)} m³",
                            Icons.arrow_upward),
                        const SizedBox(height: 12),
                        _readingRow(
                            "Present Reading",
                            "${curr.toStringAsFixed(0)} m³",
                            Icons.arrow_downward),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF176F63), Color(0xFF0E4D44)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.water_drop,
                                      color: Colors.white, size: 20),
                                  const SizedBox(width: 8),
                                  const Text(
                                    "CONSUMPTION",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                "${consumption.toStringAsFixed(2)} m³",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Charges Breakdown Card
                    _buildCard(
                      title: "CHARGES BREAKDOWN",
                      icon: Icons.receipt_outlined,
                      isHighlighted: true,
                      children: [
                        _chargeItem("Water Charge", waterCharge,
                            subtitle:
                                "${rate.toStringAsFixed(2)}/m³ × ${consumption.toStringAsFixed(2)} m³"),
                        _chargeItem("Basic Service Charge", basicServiceCharge),
                        _chargeItem(
                            "Environmental Fee (30%)", environmentalFee),
                        const Divider(height: 24, thickness: 1),
                        _chargeItem("Subtotal", subtotal, isBold: true),
                        _chargeItem("VAT (12%)", vat),
                        const Divider(height: 24, thickness: 2),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFF176F63).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "TOTAL AMOUNT",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF176F63),
                                ),
                              ),
                              Text(
                                "PHP ${totalAmount.toStringAsFixed(2)}",
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF176F63),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // Footer Note
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isPaid ? Icons.verified : Icons.info_outline,
                            color: isPaid ? Colors.green : Colors.grey.shade600,
                            size: 16,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isPaid
                                  ? "Thank you for your payment. Please keep this receipt for your records."
                                  : "Please pay before the due date to avoid penalties and service interruption.",
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Action Button
            Padding(
              padding: const EdgeInsets.all(24),
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF176F63),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 2,
                  minimumSize: const Size(double.infinity, 50),
                ),
                child: Text(
                  isPaid ? "CLOSE RECEIPT" : "PROCEED TO PAYMENT",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
    bool isHighlighted = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isHighlighted ? Colors.white : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isHighlighted
              ? const Color(0xFF176F63).withOpacity(0.2)
              : Colors.grey.shade200,
          width: isHighlighted ? 1.5 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isHighlighted
                  ? const Color(0xFF176F63).withOpacity(0.05)
                  : Colors.transparent,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Icon(icon, size: 18, color: const Color(0xFF176F63)),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF176F63),
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey.shade500),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _readingRow(String label, String value, IconData icon) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey.shade500),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _chargeItem(String label, double amount,
      {String? subtitle, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: isBold ? 15 : 13,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
                  color: isBold ? Colors.black87 : Colors.grey.shade700,
                ),
              ),
              Text(
                "PHP ${amount.toStringAsFixed(2)}",
                style: TextStyle(
                  fontSize: isBold ? 16 : 14,
                  fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
                  color: isBold ? const Color(0xFF176F63) : Colors.black87,
                ),
              ),
            ],
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
