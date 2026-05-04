import 'package:flutter/material.dart';
import 'services/api_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class AddResidentDialog extends StatefulWidget {
  const AddResidentDialog({super.key});

  @override
  State<AddResidentDialog> createState() => _AddResidentDialogState();
}

class _AddResidentDialogState extends State<AddResidentDialog> {
  // Controllers to capture input data
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _blockController = TextEditingController();
  final TextEditingController _lotController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  // ✅ Controllers for original owner (shown only for TENANT)
  final TextEditingController _originalOwnerNameController =
      TextEditingController();
  final TextEditingController _originalOwnerContactController =
      TextEditingController();
  final TextEditingController _originalOwnerEmailController =
      TextEditingController();

  String selectedType = "OWNER"; // Default dropdown value
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _blockController.dispose();
    _lotController.dispose();
    _contactController.dispose();
    _emailController.dispose();
    _originalOwnerNameController.dispose();
    _originalOwnerContactController.dispose();
    _originalOwnerEmailController.dispose();
    super.dispose();
  }

  // --- SAVE LOGIC ---
  Future<void> _handleSave() async {
    if (_nameController.text.isEmpty || _emailController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Name and Email are required!")),
      );
      return;
    }

    // Validate original owner fields if tenant
    if (selectedType == "TENANT") {
      if (_originalOwnerNameController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Original Owner Name is required for tenants!")),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    try {
      final blockLot =
          "B ${_blockController.text.trim()} L ${_lotController.text.trim()}";

      // ✅ Prepare base user data
      Map<String, dynamic> userData = {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'mobileNumber': _contactController.text.trim(),
        'blockLot': blockLot,
        'type': selectedType, // OWNER or TENANT
        'password': 'Password123!', // Default password
        'role': 'resident',
        'status': 'active',
      };

      // ✅ If tenant, add original owner information
      if (selectedType == "TENANT") {
        userData['originalOwnerName'] =
            _originalOwnerNameController.text.trim();
        userData['originalOwnerContact'] =
            _originalOwnerContactController.text.trim();
        userData['originalOwnerEmail'] =
            _originalOwnerEmailController.text.trim();
        userData['displayName'] =
            '${_nameController.text.trim()} (Tenant of ${_originalOwnerNameController.text.trim()})';
      } else {
        userData['displayName'] = _nameController.text.trim();
      }

      final response = await http
          .post(
            Uri.parse('${AppConfig.apiUrl}/auth/register'),
            body: userData,
          )
          .timeout(const Duration(seconds: 30));

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: const Color(0xFF176F63),
              content: Text(
                selectedType == "TENANT"
                    ? "Tenant added successfully under ${_originalOwnerNameController.text.trim()}!"
                    : "Resident added directly to Homeowners list!",
              ),
            ),
          );
        }
      } else {
        final errorBody = jsonDecode(response.body);
        throw Exception(errorBody['message'] ?? "Failed to save");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red,
            content: Text("Error: ${e.toString()}"),
          ),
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
        width: selectedType == "TENANT" ? 800 : 600,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                "ADD NEW HOMEOWNER",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              const Text(
                "Adding a resident here will set them as ACTIVE immediately.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                  fontWeight: FontWeight.bold,
                ),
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
                      hint: "ENTER FULL NAME",
                      controller: _nameController,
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
                                hint: "BLOCK #",
                                controller: _blockController,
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
                                hint: "LOT #",
                                controller: _lotController,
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
                              _buildDropdown(),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("CONTACT NUMBER"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      hint: "09XXXXXXXXX",
                      controller: _contactController,
                    ),
                    const SizedBox(height: 16),
                    _buildLabel("EMAIL"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      hint: "EMAIL@EXAMPLE.COM",
                      controller: _emailController,
                    ),

                    // ✅ Original Owner Fields (only visible for TENANT)
                    if (selectedType == "TENANT") ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.blue.shade200),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.home_work,
                                    size: 20, color: Colors.blue.shade700),
                                const SizedBox(width: 8),
                                Text(
                                  "ORIGINAL OWNER INFORMATION",
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildLabel("ORIGINAL OWNER NAME"),
                            const SizedBox(height: 8),
                            _buildInputBox(
                              hint: "ENTER ORIGINAL OWNER FULL NAME",
                              controller: _originalOwnerNameController,
                            ),
                            const SizedBox(height: 12),
                            _buildLabel("ORIGINAL OWNER CONTACT"),
                            const SizedBox(height: 8),
                            _buildInputBox(
                              hint: "09XXXXXXXXX",
                              controller: _originalOwnerContactController,
                            ),
                            const SizedBox(height: 12),
                            _buildLabel("ORIGINAL OWNER EMAIL"),
                            const SizedBox(height: 8),
                            _buildInputBox(
                              hint: "OWNER@EXAMPLE.COM",
                              controller: _originalOwnerEmailController,
                            ),
                          ],
                        ),
                      ),
                    ],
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
                      onPressed:
                          _isSaving ? null : () => Navigator.pop(context),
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
                              "SAVE RESIDENT",
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                    ),
                  ),
                ],
              ),
              if (selectedType == "TENANT")
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    "Note: Tenant's information will be linked to the original owner.",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // --- CUSTOM DROPDOWN ---
  Widget _buildDropdown() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedType,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black54),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Colors.black,
          ),
          items: ["OWNER", "TENANT"].map((String value) {
            return DropdownMenuItem<String>(value: value, child: Text(value));
          }).toList(),
          onChanged: (newValue) {
            setState(() {
              selectedType = newValue!;
            });
          },
        ),
      ),
    );
  }

  // --- HELPER WIDGETS ---
  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
    );
  }

  Widget _buildInputBox({
    required String hint,
    required TextEditingController controller,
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
