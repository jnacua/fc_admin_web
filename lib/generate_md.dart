import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'package:intl/intl.dart';

class GenerateMonthlyDueDialog extends StatefulWidget {
  final List<dynamic> residents;

  const GenerateMonthlyDueDialog({super.key, required this.residents});

  @override
  State<GenerateMonthlyDueDialog> createState() =>
      _GenerateMonthlyDueDialogState();
}

class _GenerateMonthlyDueDialogState extends State<GenerateMonthlyDueDialog> {
  bool isSubmitting = false;
  bool isLoadingBilledResidents = false;

  // Controller for the amount
  final TextEditingController amountController = TextEditingController(
    text: "200.00",
  );

  // Due Date Controller
  final TextEditingController _dueDateController = TextEditingController();

  // Month Dropdown State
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

  // Year Dropdown State
  int selectedYear = DateTime.now().year;
  final List<int> years = [2024, 2025, 2026, 2027, 2028, 2029, 2030];

  // Penalty rate from settings
  double _penaltyRate = 0.0;
  int _penaltyGracePeriod = 0;

  // Track which residents already have bills for the selected month/year
  Set<String> _residentsWithBills = {};

  @override
  void initState() {
    super.initState();
    _fetchLiveRate();
    _fetchPenaltySettings();
    _fetchResidentsWithBills();
    _setDefaultDueDate();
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

  // Set default due date (15 days from now)
  void _setDefaultDueDate() {
    final defaultDate = DateTime.now().add(const Duration(days: 15));
    _dueDateController.text = DateFormat('yyyy-MM-dd').format(defaultDate);
  }

  // Fetch penalty settings from SharedPreferences
  Future<void> _fetchPenaltySettings() async {
    final prefs = await SharedPreferences.getInstance();

    String? storedPenaltyRate = prefs.getString('penalty_rate');
    if (storedPenaltyRate != null) {
      setState(() {
        _penaltyRate = double.tryParse(storedPenaltyRate) ?? 0.0;
      });
      debugPrint("📡 Dynamic Penalty Rate Loaded: $_penaltyRate%");
    }

    String? storedGracePeriod = prefs.getString('penalty_grace_period');
    if (storedGracePeriod != null) {
      setState(() {
        _penaltyGracePeriod = int.tryParse(storedGracePeriod) ?? 0;
      });
      debugPrint("📡 Penalty Grace Period Loaded: $_penaltyGracePeriod days");
    }
  }

  // Fetch the monthly dues amount from settings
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

  // Fetch residents who already have bills for the selected month/year
  Future<void> _fetchResidentsWithBills() async {
    setState(() {
      isLoadingBilledResidents = true;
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
                bill['type'] == 'Monthly Dues' &&
                bill['month'] == selectedMonth &&
                bill['year'] == selectedYear)
            .toList();

        _residentsWithBills = billsForMonth
            .map((bill) => bill['userId']?.toString() ?? '')
            .where((id) => id.isNotEmpty)
            .toSet();

        debugPrint(
            "📊 Residents with Monthly Dues for $selectedMonth $selectedYear: ${_residentsWithBills.length}");
      }
    } catch (e) {
      debugPrint("❌ Error fetching residents with bills: $e");
    } finally {
      setState(() {
        isLoadingBilledResidents = false;
      });
    }
  }

  // Get residents that don't have bills yet
  List<dynamic> get _availableResidents {
    return widget.residents.where((resident) {
      final userId = resident['_id']?.toString() ?? '';
      return !_residentsWithBills.contains(userId);
    }).toList();
  }

  // Check if all residents have been billed
  bool get _allResidentsBilled {
    return _availableResidents.isEmpty && widget.residents.isNotEmpty;
  }

  // Select Due Date
  Future<void> _selectDueDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 15)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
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

  Future<void> _postToAll() async {
    if (widget.residents.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No residents found to bill.")),
      );
      return;
    }

    // Check if due date is set
    if (_dueDateController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please set a due date.")),
      );
      return;
    }

    // Check if there are any residents available to bill
    if (_allResidentsBilled) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.orange,
          content: Text(
            "All residents have already been billed for $selectedMonth $selectedYear!",
          ),
        ),
      );
      return;
    }

    setState(() => isSubmitting = true);

    int successCount = 0;
    int skippedCount = _residentsWithBills.length;
    List<String> billedResidents = [];

    double billAmount =
        double.tryParse(amountController.text.replaceAll('₱', '').trim()) ??
            200.0;

    // Only bill residents that don't have existing bills
    final residentsToBill = _availableResidents;

    for (var resident in residentsToBill) {
      final billData = {
        "userId": resident['_id'],
        "userName": resident['name'],
        "amount": billAmount,
        "type": "Monthly Dues",
        "status": "UNPAID",
        "month": selectedMonth,
        "year": selectedYear,
        "dueDate": _dueDateController.text,
        "penaltyRate": _penaltyRate,
        "penaltyGracePeriod": _penaltyGracePeriod,
        "penaltyAmount": 0.0,
      };

      final success = await ApiService.generateBill(billData);
      if (success) {
        successCount++;
        billedResidents.add(resident['name']);
      }
    }

    // ✅ AUDIT LOG - Log the bulk generation
    if (successCount > 0) {
      final auditDetails = '''
Generated Monthly Dues for $selectedMonth $selectedYear:
• Amount: ₱${billAmount.toStringAsFixed(2)}
• Due Date: ${_dueDateController.text}
• Total residents billed: $successCount
• Residents billed: ${billedResidents.take(10).join(', ')}${billedResidents.length > 10 ? '...' : ''}
• Skipped: $skippedCount residents (already have bills)
• Penalty settings: $_penaltyRate% after $_penaltyGracePeriod days
''';

      await _logAudit(
        'GENERATE_BILL',
        'MONTHLY_DUES',
        auditDetails,
        entityName: "$selectedMonth $selectedYear",
      );
    }

    if (mounted) {
      setState(() => isSubmitting = false);

      // Refresh the list of billed residents
      await _fetchResidentsWithBills();

      Navigator.pop(context, true);

      String message;
      if (skippedCount > 0) {
        message =
            "Successfully billed $successCount residents for $selectedMonth $selectedYear. Skipped $skippedCount already billed.";
      } else {
        message =
            "Successfully billed $successCount residents for $selectedMonth $selectedYear!";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF176F63),
          content: Text(message),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  void dispose() {
    amountController.dispose();
    _dueDateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final availableCount = _availableResidents.length;
    final totalCount = widget.residents.length;
    final hasBilledResidents = _residentsWithBills.isNotEmpty;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: Colors.white,
      child: SizedBox(
        width: 650,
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

              // Warning if some residents already have bills
              if (hasBilledResidents && !_allResidentsBilled)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber, color: Colors.orange),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "${_residentsWithBills.length} resident(s) already have bills for $selectedMonth $selectedYear. Only ${availableCount} resident(s) will be billed.",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Success message if all residents are billed
              if (_allResidentsBilled)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "All residents have already been billed for $selectedMonth $selectedYear!",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.green.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Penalty Info Banner
              if (_penaltyRate > 0)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline, color: Colors.blue),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _penaltyGracePeriod > 0
                              ? "⚠️ Late payment penalty: $_penaltyRate% after ${_penaltyGracePeriod} days grace period"
                              : "⚠️ Late payment penalty: $_penaltyRate%",
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.blue.shade800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Loading indicator
              if (isLoadingBilledResidents)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16.0),
                    child: CircularProgressIndicator(),
                  ),
                ),

              if (!isLoadingBilledResidents)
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
                      const SizedBox(height: 20),
                      _buildRow("SELECT BILLING YEAR:", _buildYearDropdown()),
                      const SizedBox(height: 20),
                      _buildRow(
                        "DUE DATE:",
                        _buildDueDateField(context),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 30),

              // Summary info
              if (!isLoadingBilledResidents && !_allResidentsBilled)
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF176F63).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Residents to be billed:",
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "$availableCount / $totalCount",
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF176F63),
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 40),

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
                      onPressed: (isSubmitting ||
                              isLoadingBilledResidents ||
                              _allResidentsBilled)
                          ? null
                          : _postToAll,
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
                          : Text(
                              _allResidentsBilled
                                  ? "ALL BILLED"
                                  : "POST TO ALL",
                              style:
                                  const TextStyle(fontWeight: FontWeight.w900),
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

  Widget _buildDueDateField(BuildContext context) {
    return GestureDetector(
      onTap: () => _selectDueDate(context),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          border: Border.all(color: Colors.black54),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                _dueDateController.text.isEmpty
                    ? "Select Due Date"
                    : _dueDateController.text,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: _dueDateController.text.isEmpty
                      ? Colors.grey.shade600
                      : Colors.black,
                ),
              ),
            ),
            const Icon(Icons.calendar_today,
                size: 18, color: Color(0xFF176F63)),
          ],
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
              _fetchResidentsWithBills();
            });
          },
          items: months.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildYearDropdown() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        border: Border.all(color: Colors.black54),
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: selectedYear,
          isExpanded: true,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
          onChanged: (int? newValue) {
            setState(() {
              selectedYear = newValue!;
              _fetchResidentsWithBills();
            });
          },
          items: years.map<DropdownMenuItem<int>>((int value) {
            return DropdownMenuItem<int>(
              value: value,
              child: Text(value.toString()),
            );
          }).toList(),
        ),
      ),
    );
  }
}
