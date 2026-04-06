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
  bool isAutoGenerate = true;
  bool isSubmitting = false;

  // Controllers for editable fields
  final TextEditingController amountController = TextEditingController(
    text: "200.00",
  );
  final TextEditingController scheduleController = TextEditingController(
    text: "EVERY 1st WEEK OF THE MONTH",
  );

  @override
  void dispose() {
    amountController.dispose();
    scheduleController.dispose();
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
        "userName": resident['name'], // Helpful for your table view
        "amount": billAmount,
        "type": "Monthly Dues",
        "status": "UNPAID",
        "month": "April", // You can make this dynamic
        "year": 2026,
      });
      if (success) successCount++;
    }

    if (mounted) {
      setState(() => isSubmitting = false);
      Navigator.pop(context); // Close dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Successfully posted bills to $successCount residents!",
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
                    const SizedBox(height: 16),

                    // ROW 2: SCHEDULE
                    _buildRow(
                      "SCHEDULE BILLING:",
                      _buildEditableTextField(
                        controller: scheduleController,
                        hint: "Schedule",
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ROW 3: TOGGLE
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "AUTO GENERATE BILLS:",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 14,
                          ),
                        ),
                        Transform.scale(
                          scale: 1.2,
                          child: Switch(
                            value: isAutoGenerate,
                            activeColor: Colors.white,
                            activeTrackColor: const Color(0xFF176F63),
                            inactiveThumbColor: Colors.black,
                            inactiveTrackColor: Colors.grey[300],
                            onChanged: (val) {
                              setState(() => isAutoGenerate = val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              // --- MIDDLE BUTTONS (Grey) ---
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildGreyButton("GENERATE BILL"),
                  const SizedBox(width: 20),
                  _buildGreyButton("VIEW BILL"),
                ],
              ),
              const SizedBox(height: 40),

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
      height: 35,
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
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
        ),
      ),
    );
  }

  Widget _buildGreyButton(String text) {
    return SizedBox(
      width: 140,
      height: 35,
      child: ElevatedButton(
        onPressed: () {},
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[300],
          foregroundColor: Colors.grey[700],
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
        ),
      ),
    );
  }
}
