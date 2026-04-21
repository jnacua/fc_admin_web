import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ✅ Added for dynamic settings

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
  void initState() {
    super.initState();
    _fetchLiveRate(); // ✅ Fetch the amount from Settings on startup
  }

  // ✅ NEW: Fetch the monthly dues amount from settings
  Future<void> _fetchLiveRate() async {
    final prefs = await SharedPreferences.getInstance();
    String? storedDues = prefs.getString('monthly_dues');
    if (storedDues != null) {
      setState(() {
        amountController.text = storedDues;
      });
      debugPrint("📡 Dynamic Monthly Dues Loaded: $storedDues");
    }
  }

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
    // Clean the currency symbol if the user typed it manually
    double billAmount =
        double.tryParse(amountController.text.replaceAll('₱', '').trim()) ??
        200.0;

    // Loop through every resident and hit the API
    for (var resident in widget.residents) {
      // ✅ ENSURE: resident['_id'] is a valid MongoDB ObjectId string
      final success = await ApiService.generateBill({
        "userId": resident['_id'], // This links to the User model for emails
        "userName": resident['name'],
        "amount": billAmount,
        "type": "Monthly Dues",
        "status": "UNPAID",
        "month": selectedMonth,
        "year": 2026,
      });
      if (success) successCount++;
    }

    if (mounted) {
      setState(() => isSubmitting = false);
      Navigator.pop(context, true); // ✅ Pass 'true' back to refresh the list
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
              const Text(
                "GENERATE MONTHLY DUE BILL",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              // ✅ Dynamic indicator that it reflects Settings
              const Text(
                "Note: Amount automatically reflects your Settings preferences.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF176F63),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  children: [
                    _buildRow(
                      "MONTHLY DUE AMOUNT:",
                      _buildEditableTextField(
                        controller: amountController,
                        hint: "₱ 0.00",
                      ),
                    ),
                    const SizedBox(height: 20),
                    _buildRow("SELECT BILLING MONTH:", _buildMonthDropdown()),
                  ],
                ),
              ),
              const SizedBox(height: 50),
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
        keyboardType: TextInputType.number,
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
