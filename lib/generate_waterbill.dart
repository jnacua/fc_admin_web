import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'services/api_service.dart';
import 'waterbill_receipt.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

class GenerateWaterBillDialog extends StatefulWidget {
  final List<dynamic> residents;
  final double waterRate;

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
  int selectedYear = DateTime.now().year;
  double _liveWaterRate = 0.0;
  double _previousMeterReading = 0;
  bool _isLoadingPrevReading = false;
  bool _isLoadingResidents = false;
  bool _isEditingPrevReading = false;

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
  List<dynamic> _allResidents = [];
  Set<String> _residentsWithBills = {};

  @override
  void initState() {
    super.initState();
    _liveWaterRate = widget.waterRate;
    _fetchLiveRate();
    _allResidents = widget.residents.where((user) {
      final name = user['name']?.toString() ?? '';
      return name.isNotEmpty;
    }).toList();
    filteredResidents = List.from(_allResidents);
    _fetchResidentsWithBills();

    _prevReadingController.addListener(() {
      if (_prevReadingController.text.isNotEmpty &&
          double.tryParse(_prevReadingController.text) != null) {
        setState(() {
          _isEditingPrevReading = true;
        });
      } else {
        setState(() {
          _isEditingPrevReading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _prevReadingController.dispose();
    _currReadingController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  // ================= AUDIT LOGGING HELPER =================
  Future<void> _logAudit(String action, String entity, String details,
      {String? entityId, String? entityName}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      await http.post(
        Uri.parse('${AppConfig.apiUrl}/audit/log'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'action': action,
          'entity': entity,
          'entityId': entityId,
          'entityName': entityName,
          'details': details,
        }),
      );
      debugPrint("✅ Audit logged: $action - $entity");
    } catch (e) {
      debugPrint("❌ Audit log error: $e");
    }
  }

  Future<void> _fetchLiveRate() async {
    final prefs = await SharedPreferences.getInstance();
    String? storedRate = prefs.getString('water_rate');
    if (storedRate != null) {
      setState(() {
        _liveWaterRate = double.tryParse(storedRate) ?? widget.waterRate;
      });
      debugPrint("📡 Dynamic Water Rate Loaded: $_liveWaterRate per m³");
    }
  }

  Future<void> _fetchResidentsWithBills() async {
    setState(() {
      _isLoadingResidents = true;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/payments/all'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> bills = jsonDecode(response.body);

        final billsForMonth = bills
            .where((bill) =>
                bill['type'] == 'Water Bill' &&
                bill['month'] == selectedMonth &&
                bill['year'] == selectedYear)
            .toList();

        _residentsWithBills = billsForMonth
            .map((bill) => bill['userId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();

        debugPrint(
            "📊 Residents with bills for $selectedMonth $selectedYear: ${_residentsWithBills.length}");
      }

      _updateFilteredResidents();
    } catch (e) {
      debugPrint("❌ Error fetching residents with bills: $e");
      _updateFilteredResidents();
    } finally {
      setState(() {
        _isLoadingResidents = false;
      });
    }
  }

  void _updateFilteredResidents() {
    setState(() {
      filteredResidents = _allResidents.where((resident) {
        final userId = resident['_id']?.toString() ?? '';
        return !_residentsWithBills.contains(userId);
      }).toList();

      if (selectedUserId != null &&
          !filteredResidents
              .any((r) => r['_id'].toString() == selectedUserId)) {
        selectedUserId = null;
        _prevReadingController.clear();
        _currReadingController.clear();
        _isEditingPrevReading = false;
      }
    });

    debugPrint(
        "📊 Available residents without bills: ${filteredResidents.length}");
  }

  Future<void> _fetchPreviousMeterReading(
      String userId, String month, int year) async {
    setState(() {
      _isLoadingPrevReading = true;
      _isEditingPrevReading = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      int monthIndex = months.indexOf(month);
      int prevMonthIndex = monthIndex - 1;
      int prevYear = year;

      if (prevMonthIndex < 0) {
        prevMonthIndex = 11;
        prevYear = year - 1;
      }

      final prevMonth = months[prevMonthIndex];

      final response = await http.get(
        Uri.parse('${AppConfig.apiUrl}/payments/user/$userId'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> bills = jsonDecode(response.body);

        final previousBill = bills.firstWhere(
          (bill) =>
              bill['type'] == 'Water Bill' &&
              bill['month'] == prevMonth &&
              bill['year'] == prevYear,
          orElse: () => null,
        );

        if (previousBill != null && previousBill['currReading'] != null) {
          final fetchedReading = previousBill['currReading'].toDouble();
          setState(() {
            _previousMeterReading = fetchedReading;
            _prevReadingController.text = _previousMeterReading.toString();
          });
          debugPrint(
              "✅ Previous meter reading found: $_previousMeterReading m³");

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Previous reading auto-filled: ${_previousMeterReading.toStringAsFixed(0)} m³",
                style: const TextStyle(fontSize: 12),
              ),
              duration: const Duration(seconds: 2),
              backgroundColor: const Color(0xFF176F63),
            ),
          );
        } else {
          setState(() {
            _previousMeterReading = 0;
            _prevReadingController.text = "0";
          });
          debugPrint("⚠️ No previous reading found. Starting from 0");

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "New resident - starting meter reading from 0",
                style: TextStyle(fontSize: 12),
              ),
              duration: Duration(seconds: 2),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("❌ Error fetching previous meter reading: $e");
      setState(() {
        _previousMeterReading = 0;
        _prevReadingController.text = "0";
      });
    } finally {
      setState(() => _isLoadingPrevReading = false);
    }
  }

  double _calculateConsumption(double prevReading, double currReading) {
    return currReading - prevReading;
  }

  Map<String, dynamic> _calculateWaterBill(double consumption) {
    if (consumption <= 0) {
      return {
        'waterCharge': 0,
        'basicServiceCharge': 50.00,
        'environmentalFee': 0,
        'vat': 0,
        'totalAmount': 50.00,
      };
    }

    final waterCharge = consumption * _liveWaterRate;
    final basicServiceCharge = 50.00;
    final environmentalFee = waterCharge * 0.30;
    final subtotal = waterCharge + basicServiceCharge + environmentalFee;
    final vat = subtotal * 0.12;
    final totalAmount = subtotal + vat;

    debugPrint("=== WATER BILL CALCULATION (Updated) ===");
    debugPrint("Rate per m³: ₱${_liveWaterRate}");
    debugPrint("Consumption: $consumption m³");
    debugPrint("Water Charge: ₱${waterCharge.toStringAsFixed(2)}");
    debugPrint(
        "Basic Service Charge: ₱${basicServiceCharge.toStringAsFixed(2)}");
    debugPrint(
        "Environmental Fee (30%): ₱${environmentalFee.toStringAsFixed(2)}");
    debugPrint("Subtotal: ₱${subtotal.toStringAsFixed(2)}");
    debugPrint("VAT (12%): ₱${vat.toStringAsFixed(2)}");
    debugPrint("TOTAL: ₱${totalAmount.toStringAsFixed(2)}");

    return {
      'waterCharge': waterCharge,
      'basicServiceCharge': basicServiceCharge,
      'environmentalFee': environmentalFee,
      'vat': vat,
      'totalAmount': totalAmount,
    };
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
            content:
                Text("Please select a resident and enter present reading")),
      );
      return;
    }

    setState(() => isSaving = true);

    final selectedResident = filteredResidents.firstWhere(
      (r) => r['_id'] == selectedUserId,
      orElse: () => {"name": "Resident"},
    );

    double prevReading = double.tryParse(_prevReadingController.text) ?? 0;
    double currReading = double.tryParse(_currReadingController.text) ?? 0;
    double consumption = _calculateConsumption(prevReading, currReading);

    if (consumption < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text("Present reading cannot be less than previous reading")),
      );
      setState(() => isSaving = false);
      return;
    }

    final billCalculation = _calculateWaterBill(consumption);
    final totalAmount = billCalculation['totalAmount'];

    final billData = {
      "userId": selectedUserId,
      "userName": selectedResident['name'],
      "type": "Water Bill",
      "month": selectedMonth,
      "year": selectedYear,
      "prevReading": prevReading,
      "currReading": currReading,
      "consumption": consumption,
      "ratePerCubic": _liveWaterRate,
      "waterCharge": billCalculation['waterCharge'],
      "basicServiceCharge": billCalculation['basicServiceCharge'],
      "environmentalFee": billCalculation['environmentalFee'],
      "vat": billCalculation['vat'],
      "amount": totalAmount,
      "status": "UNPAID",
      "dueDate": _dueDateController.text.isEmpty
          ? DateTime.now().add(const Duration(days: 15)).toIso8601String()
          : _dueDateController.text,
    };

    bool success = await ApiService.createBill(billData);

    if (!mounted) return;

    if (success) {
      // ✅ AUDIT LOG - Log the water bill generation
      final auditDetails = '''
Generated Water Bill:
• Resident: ${selectedResident['name']}
• Period: $selectedMonth $selectedYear
• Previous Reading: $prevReading m³
• Present Reading: $currReading m³
• Consumption: ${consumption.toStringAsFixed(2)} m³
• Rate: ₱${_liveWaterRate.toStringAsFixed(2)}/m³
• Water Charge: ₱${(consumption * _liveWaterRate).toStringAsFixed(2)}
• Total Amount: ₱${totalAmount.toStringAsFixed(2)}
• Due Date: ${_dueDateController.text.isEmpty ? DateTime.now().add(const Duration(days: 15)).toIso8601String() : _dueDateController.text}
''';

      await _logAudit(
        'GENERATE_BILL',
        'WATER_BILL',
        auditDetails,
        entityId: selectedUserId,
        entityName: selectedResident['name'],
      );

      await _fetchResidentsWithBills();
      Navigator.pop(context, true);
      showDialog(
        context: context,
        builder: (context) => WaterBillReceiptDialog(billData: billData),
      );
    } else {
      setState(() => isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text(
                "Error saving bill. Check if bill already exists for this month.")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    double prevReading = double.tryParse(_prevReadingController.text) ?? 0;
    double currReading = double.tryParse(_currReadingController.text) ?? 0;
    double consumption = _calculateConsumption(prevReading, currReading);
    double estimatedTotal = consumption > 0
        ? _calculateWaterBill(consumption)['totalAmount']
        : 50.00;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: Colors.white,
      child: SizedBox(
        width: 1000,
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
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Current Rate: ₱${_liveWaterRate.toStringAsFixed(2)} per m³",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF176F63),
                  ),
                ),
              ),
              const SizedBox(height: 16),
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
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                "BILLING MONTH :",
                                style: TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  height: 35,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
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
                                          child: Text(value,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold)),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          selectedMonth = val!;
                                          _fetchResidentsWithBills();
                                        });
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Row(
                            children: [
                              const Text(
                                "YEAR :",
                                style: TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  height: 35,
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 8),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Colors.grey),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<int>(
                                      value: selectedYear,
                                      isDense: true,
                                      items: [2024, 2025, 2026, 2027, 2028]
                                          .map((int value) {
                                        return DropdownMenuItem<int>(
                                          value: value,
                                          child: Text(value.toString(),
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold)),
                                        );
                                      }).toList(),
                                      onChanged: (val) {
                                        setState(() {
                                          selectedYear = val!;
                                          _fetchResidentsWithBills();
                                        });
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "SELECT RESIDENT",
                      style:
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    _isLoadingResidents
                        ? const Center(child: CircularProgressIndicator())
                        : filteredResidents.isEmpty
                            ? Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.green.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.green.shade200),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.check_circle,
                                        color: Colors.green),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        "All residents have been billed for this month",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : DropdownButtonFormField<String>(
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
                                    child: Text(
                                        r['name'].toString().toUpperCase()),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  setState(() {
                                    selectedUserId = val;
                                    if (val != null) {
                                      _fetchPreviousMeterReading(
                                          val, selectedMonth, selectedYear);
                                    }
                                  });
                                },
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
                                    fontSize: 11, fontWeight: FontWeight.w900),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectDate(context),
                                  child: IgnorePointer(
                                    child: Container(
                                      height: 35,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: Colors.grey),
                                      ),
                                      child: TextField(
                                        controller: _dueDateController,
                                        decoration: const InputDecoration(
                                          hintText: "YYYY-MM-DD",
                                          suffixIcon: Icon(Icons.calendar_today,
                                              size: 16),
                                          border: InputBorder.none,
                                          isDense: true,
                                        ),
                                        style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold),
                                      ),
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
                child: Column(
                  children: [
                    _buildLabelInput(
                      "PREVIOUS READING (m³):",
                      controller: _prevReadingController,
                      placeholder: "Previous month's meter reading",
                      isLoading: _isLoadingPrevReading,
                      suffix: "m³",
                      enabled: true,
                      tooltip:
                          "Auto-fetched from previous month's bill - you can edit manually",
                    ),
                    const SizedBox(height: 12),
                    _buildLabelInput(
                      "PRESENT READING (m³):",
                      controller: _currReadingController,
                      placeholder: "Current meter reading",
                      suffix: "m³",
                    ),
                    const SizedBox(height: 12),
                    if (_currReadingController.text.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Water Consumption:",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text("${consumption.toStringAsFixed(2)} m³",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF176F63))),
                              ],
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Rate per m³:",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text("₱${_liveWaterRate.toStringAsFixed(2)}"),
                              ],
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Water Charge:",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text(
                                    "₱ ${(consumption * _liveWaterRate).toStringAsFixed(2)}"),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Basic Service Charge:",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text("₱ 50.00"),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Environmental Fee (30%):",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text(
                                    "₱ ${((consumption * _liveWaterRate) * 0.30).toStringAsFixed(2)}"),
                              ],
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("VAT (12%):",
                                    style:
                                        TextStyle(fontWeight: FontWeight.bold)),
                                Text(
                                    "₱ ${(estimatedTotal - (estimatedTotal / 1.12)).toStringAsFixed(2)}"),
                              ],
                            ),
                            const Divider(),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("TOTAL AMOUNT:",
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Color(0xFF176F63))),
                                Text("₱ ${estimatedTotal.toStringAsFixed(2)}",
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Color(0xFF176F63))),
                              ],
                            ),
                          ],
                        ),
                      ),
                    if (_isEditingPrevReading)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.orange.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.edit_note,
                                  size: 16, color: Colors.orange),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  "Manual override: Using custom previous reading value",
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.orange.shade800,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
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
          style:
              TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: text),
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
    bool isLoading = false,
    String suffix = "",
    bool enabled = true,
    String? tooltip,
  }) {
    return Row(
      children: [
        SizedBox(
            width: 180,
            child: Row(
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w900)),
                if (tooltip != null)
                  Tooltip(
                    message: tooltip,
                    child: const Icon(Icons.info_outline,
                        size: 14, color: Colors.grey),
                  ),
              ],
            )),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 35,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: enabled ? Colors.white : Colors.grey[100],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey),
            ),
            child: isLoading
                ? const Center(
                    child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2)))
                : TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    enabled: enabled,
                    decoration: InputDecoration(
                      hintText: placeholder,
                      suffixText: suffix,
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }
}
