import 'package:flutter/material.dart';
import 'services/api_service.dart';

class GenerateMonthlyDueDialog extends StatefulWidget {
  final List<dynamic>
  residents; // Receives the list of residents from the screen

  const GenerateMonthlyDueDialog({super.key, required this.residents});

  @override
  State<GenerateMonthlyDueDialog> createState() =>
      _GenerateMonthlyDueDialogState();
}

class _GenerateMonthlyDueDialogState extends State<GenerateMonthlyDueDialog> {
  bool isSubmitting = false;

  // Controller for the amount
  final TextEditingController amountController = TextEditingController(
    text: "200.00",
  );

  // ✅ Month Dropdown State
  String selectedMonth = "April";
  final List<String> months = [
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
  void dispose() {
    amountController.dispose();
    super.dispose();
  }

  // ✅ FUNCTION: Loop through all residents and create a bill for each
  Future<void> _postToAll() async {
    if (widget.residents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No residents found to bill.")),
      );
      return;
    }

    setState(() => isSubmitting = true);

    int successCount = 0;
    double billAmount =
        double.tryParse(amountController.text.replaceAll('₱', '').trim()) ??
        200.0;

    // Loop through every resident and hit the API
    for (var resident in widget.residents) {
      final success = await ApiService.generateBill({
        "userId": resident['_id'],
        "userName": resident['name'],
        "amount": billAmount,
        "type": "Monthly Dues",
        "status": "UNPAID",
        "month": selectedMonth, // ✅ Uses the selected month from dropdown
        "year": 2026,
      });
      if (success) successCount++;
    }

    if (mounted) {
      setState(() => isSubmitting = false);
      Navigator.pop(context); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF176F63),
          content: Text(
            "Successfully posted $selectedMonth bills to $successCount residents!",
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: Colors.white,
      child: SizedBox(
        width: 600,
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- TITLE ---
              const Text(
                "GENERATE MONTHLY DUE BILL",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 40),

              // --- INPUTS ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    // ROW 1: AMOUNT
                    _buildRow(
                      "MONTHLY DUE AMOUNT:",
                      _buildEditableTextField(
                        controller: amountController,
                        hint: "₱ 200.00",
                      ),
                    ),
                    const SizedBox(height: 20),

                    // ROW 2: MONTH DROPDOWN (Replaced Schedule)
                    _buildRow("SELECT BILLING MONTH:", _buildMonthDropdown()),
                  ],
                ),
              ),
              const SizedBox(height: 50),

              // --- BOTTOM BUTTONS (Action) ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        foregroundColor: Colors.grey[700],
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: const Text(
                        "CANCEL",
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  SizedBox(
                    width: 160,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: isSubmitting ? null : _postToAll,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              "POST TO ALL",
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---

  Widget _buildRow(String label, Widget input) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
        ),
        SizedBox(width: 250, child: input),
      ],
    );
  }

  Widget _buildEditableTextField({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        border: Border.all(color: Colors.black54),
        borderRadius: BorderRadius.circular(4),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: TextField(
        controller: controller,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
        ),
      ),
    );
  }

  Widget _buildMonthDropdown() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        border: Border.all(color: Colors.black54),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedMonth,
          isExpanded: true,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          onChanged: (String? newValue) {
            setState(() {
              selectedMonth = newValue!;
            });
          },
          items: months.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
        ),
      ),
    );
  }
}
