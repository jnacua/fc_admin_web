import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'waterbill_receipt.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ✅ Added for dynamic settings

class GenerateWaterBillDialog extends StatefulWidget {
  final List<dynamic> residents;
  final double waterRate; // This acts as a fallback/initial value

  const GenerateWaterBillDialog({
    super.key,
    required this.residents,
    required this.waterRate,
  });

  @override
  State<GenerateWaterBillDialog> createState() =>
      _GenerateWaterBillDialogState();
}

class _GenerateWaterBillDialogState extends State<GenerateWaterBillDialog> {
  final TextEditingController _prevReadingController = TextEditingController();
  final TextEditingController _currReadingController = TextEditingController();
  final TextEditingController _dueDateController = TextEditingController();

  String selectedMonth = "JANUARY";
  double _liveWaterRate = 0.0; // ✅ Internal variable to hold the dynamic price

  final List<String> months = [
    "JANUARY",
    "FEBRUARY",
    "MARCH",
    "APRIL",
    "MAY",
    "JUNE",
    "JULY",
    "AUGUST",
    "SEPTEMBER",
    "OCTOBER",
    "NOVEMBER",
    "DECEMBER",
  ];

  String? selectedUserId;
  bool isSaving = false;
  late List<dynamic> filteredResidents;

  @override
  void initState() {
    super.initState();
    _liveWaterRate = widget.waterRate; // Set initial value from widget
    _fetchLiveRate(); // ✅ Fetch the actual value from Settings/Storage
    filteredResidents = widget.residents.where((user) {
      final name = user['name']?.toString() ?? '';
      return name.isNotEmpty;
    }).toList();
  }

  // ✅ NEW: Fetch whatever amount is on the settings water bill price
  Future<void> _fetchLiveRate() async {
    final prefs = await SharedPreferences.getInstance();
    String? storedRate = prefs.getString('water_rate');
    if (storedRate != null) {
      setState(() {
        _liveWaterRate = double.tryParse(storedRate) ?? widget.waterRate;
      });
      debugPrint("📡 Dynamic Water Rate Loaded: $_liveWaterRate");
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 15)),
      firstDate: DateTime(2020),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF176F63),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _dueDateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _handleGenerate() async {
    if (selectedUserId == null || _currReadingController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select a resident and enter readings"),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    final selectedResident = filteredResidents.firstWhere(
      (r) => r['_id'] == selectedUserId,
      orElse: () => {"name": "Resident"},
    );

    double prev = double.tryParse(_prevReadingController.text) ?? 0;
    double curr = double.tryParse(_currReadingController.text) ?? 0;
    double consumption = curr - prev;

    // ✅ Calculation now uses _liveWaterRate from Settings
    final billData = {
      "userId": selectedUserId,
      "userName": selectedResident['name'],
      "type": "Water Bill",
      "month": selectedMonth,
      "prevReading": prev,
      "currReading": curr,
      "ratePerCubic": _liveWaterRate, // ✅ Dynamic Rate reflecting Settings
      "amount": consumption * _liveWaterRate, // ✅ Total based on Settings price
      "status": "UNPAID",
      "dueDate": _dueDateController.text.isEmpty
          ? DateTime.now().add(const Duration(days: 15)).toIso8601String()
          : _dueDateController.text,
    };

    bool success = await ApiService.createBill(billData);

    if (!mounted) return;

    if (success) {
      Navigator.pop(context, true);
      showDialog(
        context: context,
        builder: (context) => WaterBillReceiptDialog(billData: billData),
      );
    } else {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Error saving bill. Check if date is valid."),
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
        width: 850,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "GENERATE WATER BILL",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              // ✅ Dynamic visual indicator of the rate from Settings
              Text(
                "CURRENT SETTINGS RATE: ₱ ${_liveWaterRate.toStringAsFixed(2)} / m³",
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF176F63),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                "ACCOUNT INFORMATION",
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: _boxDecoration(),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(),
                      ),
                      hint: const Text("SELECT RESIDENT NAME"),
                      value: selectedUserId,
                      items: filteredResidents.map((r) {
                        return DropdownMenuItem<String>(
                          value: r['_id'].toString(),
                          child: Text(r['name'].toString().toUpperCase()),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => selectedUserId = val),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                "DUE DATE :",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectDate(context),
                                  child: IgnorePointer(
                                    child: Container(
                                      height: 35,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey),
                                      ),
                                      child: TextField(
                                        controller: _dueDateController,
                                        decoration: const InputDecoration(
                                          hintText: "YYYY-MM-DD",
                                          suffixIcon: Icon(
                                            Icons.calendar_today,
                                            size: 16,
                                          ),
                                          border: InputBorder.none,
                                          isDense: true,
                                        ),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                "BILLING MONTH :",
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  height: 35,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.grey),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: selectedMonth,
                                      isDense: true,
                                      items: months.map((String value) {
                                        return DropdownMenuItem<String>(
                                          value: value,
                                          child: Text(
                                            value,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (val) =>
                                          setState(() => selectedMonth = val!),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                "METER READINGS",
                style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Container(
                decoration: _boxDecoration(),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    _buildLabelInput(
                      "PREVIOUS READING:",
                      controller: _prevReadingController,
                      placeholder: "0",
                    ),
                    const SizedBox(width: 12),
                    _buildLabelInput(
                      "PRESENT READING:",
                      controller: _currReadingController,
                      placeholder: "0",
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _actionButton(
                    "CANCEL",
                    Colors.grey[300]!,
                    Colors.black,
                    () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 24),
                  _actionButton(
                    isSaving ? "SAVING..." : "GENERATE",
                    const Color(0xFF176F63),
                    Colors.white,
                    isSaving ? null : _handleGenerate,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton(
    String label,
    Color bg,
    Color text,
    VoidCallback? onPressed,
  ) {
    return SizedBox(
      width: 180,
      height: 50,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 18,
            color: text,
          ),
        ),
      ),
    );
  }

  BoxDecoration _boxDecoration() => BoxDecoration(
    color: Colors.grey[200],
    border: Border.all(color: Colors.black),
    borderRadius: BorderRadius.circular(4),
  );

  Widget _buildLabelInput(
    String label, {
    TextEditingController? controller,
    String? placeholder,
  }) {
    return Expanded(
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              height: 35,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey),
              ),
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: placeholder,
                  border: InputBorder.none,
                  isDense: true,
                ),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
