import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';
import 'services/api_service.dart';

class EditResidentDialog extends StatefulWidget {
  final Map<String, dynamic> resident;

  const EditResidentDialog({super.key, required this.resident});

  @override
  State<EditResidentDialog> createState() => _EditResidentDialogState();
}

class _EditResidentDialogState extends State<EditResidentDialog> {
  late TextEditingController nameController;
  late TextEditingController blockController;
  late TextEditingController lotController;
  late TextEditingController contactController;
  late TextEditingController emailController;
  String? selectedType;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.resident['name'] ?? '');

    // ✅ FIXED PARSING: Handles extra spaces or missing parts safely
    String blockLot = widget.resident['blockLot'] ?? '';
    List<String> parts = blockLot.trim().split(RegExp(r'\s+'));
    blockController = TextEditingController(
      text: parts.isNotEmpty ? parts[0] : '',
    );
    lotController = TextEditingController(
      text: parts.length > 1 ? parts[1] : '',
    );

    contactController = TextEditingController(
      text: widget.resident['mobileNumber'] ?? '',
    );
    emailController = TextEditingController(
      text: widget.resident['email'] ?? '',
    );

    // ✅ UI CONSISTENCY: Ensure uppercase to match dropdown items
    selectedType = (widget.resident['type'] ?? 'OWNER')
        .toString()
        .toUpperCase();
  }

  @override
  void dispose() {
    nameController.dispose();
    blockController.dispose();
    lotController.dispose();
    contactController.dispose();
    emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      // ✅ THE PAYLOAD: Combines Block/Lot into the single field expected by authRoute.js
      final Map<String, dynamic> updatedData = {
        "name": nameController.text.trim(),
        "blockLot":
            "${blockController.text.trim()} ${lotController.text.trim()}"
                .trim(),
        "mobileNumber": contactController.text.trim(),
        "email": emailController.text.trim(),
        "type": selectedType
            ?.toUpperCase(), // Backend usually expects 'OWNER' or 'TENANT'
        "role": (widget.resident['role'] ?? "resident")
            .toString()
            .toLowerCase(),
      };

      // ✅ API CALL: Matches backend router.patch('/update-resident/:id')
      final response = await http.patch(
        Uri.parse(
          '${AppConfig.apiUrl}/auth/update-resident/${widget.resident['_id']}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(updatedData),
      );

      if (response.statusCode == 200) {
        if (mounted) {
          // ✅ Returning 'true' allows the Homeowners Screen to call _fetchUsersFromDB()
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Resident updated successfully!")),
          );
        }
      } else {
        final errorData = jsonDecode(response.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Error: ${errorData['message'] ?? 'Update failed'}",
              ),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Update Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Network error. Please try again.")),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: Colors.white,
      child: SizedBox(
        width: 600,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "EDIT RESIDENT",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 30),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel("NAME"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      controller: nameController,
                      hint: "ENTER NAME",
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("BLOCK:"),
                              const SizedBox(height: 8),
                              _buildInputBox(
                                controller: blockController,
                                hint: "BLOCK",
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("LOT:"),
                              const SizedBox(height: 8),
                              _buildInputBox(
                                controller: lotController,
                                hint: "LOT",
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("TYPE:"),
                              const SizedBox(height: 8),
                              Container(
                                height: 48,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedType,
                                    isExpanded: true,
                                    items: ["OWNER", "TENANT"].map((
                                      String value,
                                    ) {
                                      return DropdownMenuItem<String>(
                                        value: value,
                                        child: Text(
                                          value,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (newValue) {
                                      setState(() => selectedType = newValue);
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("CONTACT NUMBER"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      controller: contactController,
                      hint: "ENTER CONTACT NUMBER",
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("EMAIL"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      controller: emailController,
                      hint: "ENTER EMAIL ADDRESS",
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
                        foregroundColor: Colors.black54,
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
                      onPressed: _isSaving ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              "SAVE CHANGES",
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

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
    );
  }

  Widget _buildInputBox({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: Colors.black54,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }
}
