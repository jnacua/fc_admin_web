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

  // Controllers for original owner fields
  late TextEditingController originalOwnerNameController;
  late TextEditingController originalOwnerContactController;
  late TextEditingController originalOwnerEmailController;

  String? selectedType;
  bool _isSaving = false;
  bool _showOriginalOwnerFields = false;

  // Store original values for audit comparison
  Map<String, dynamic> _originalValues = {};

  @override
  void initState() {
    super.initState();

    // Store original values for audit comparison
    _originalValues = {
      'name': widget.resident['name'] ?? '',
      'blockLot': widget.resident['blockLot'] ?? '',
      'mobileNumber': widget.resident['mobileNumber'] ?? '',
      'email': widget.resident['email'] ?? '',
      'type': (widget.resident['type'] ?? 'OWNER').toString().toUpperCase(),
      'originalOwnerName': widget.resident['originalOwnerName'] ?? '',
      'originalOwnerContact': widget.resident['originalOwnerContact'] ?? '',
      'originalOwnerEmail': widget.resident['originalOwnerEmail'] ?? '',
    };

    nameController = TextEditingController(text: widget.resident['name'] ?? '');

    // Parse blockLot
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

    // Initialize original owner controllers
    originalOwnerNameController = TextEditingController(
      text: widget.resident['originalOwnerName'] ?? '',
    );
    originalOwnerContactController = TextEditingController(
      text: widget.resident['originalOwnerContact'] ?? '',
    );
    originalOwnerEmailController = TextEditingController(
      text: widget.resident['originalOwnerEmail'] ?? '',
    );

    selectedType =
        (widget.resident['type'] ?? 'OWNER').toString().toUpperCase();

    // Show original owner fields if currently a tenant
    _showOriginalOwnerFields = selectedType == 'TENANT';
  }

  @override
  void dispose() {
    nameController.dispose();
    blockController.dispose();
    lotController.dispose();
    contactController.dispose();
    emailController.dispose();
    originalOwnerNameController.dispose();
    originalOwnerContactController.dispose();
    originalOwnerEmailController.dispose();
    super.dispose();
  }

  // ================= AUDIT LOGGING HELPER =================
  Future<void> _logAudit(String action, String entity, String details,
      {String? entityId, String? entityName}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      // Get current user info
      final userName = prefs.getString('user_name') ?? 'Unknown User';
      final userRole = prefs.getString('user_role') ?? 'ADMIN';

      await http.post(
        Uri.parse('${AppConfig.apiUrl}/audit/log'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'action': action, // 'UPDATE' instead of 'EDIT'
          'entity': entity, // 'USER' instead of 'RESIDENT'
          'entityId': entityId,
          'entityName': entityName,
          'details': details,
          'userName': userName,
          'userRole': userRole,
        }),
      );
      debugPrint("✅ Audit logged: $action - $entity - $details");
    } catch (e) {
      debugPrint("❌ Audit log error: $e");
    }
  }

  // Get changes description for audit trail
  String _getChangesDescription(Map<String, dynamic> newData) {
    List<String> changes = [];

    if (_originalValues['name'] != newData['name']) {
      changes.add("Name: '${_originalValues['name']}' → '${newData['name']}'");
    }

    if (_originalValues['blockLot'] != newData['blockLot']) {
      changes.add(
          "Address: '${_originalValues['blockLot']}' → '${newData['blockLot']}'");
    }

    if (_originalValues['mobileNumber'] != newData['mobileNumber']) {
      changes.add(
          "Contact: '${_originalValues['mobileNumber']}' → '${newData['mobileNumber']}'");
    }

    if (_originalValues['email'] != newData['email']) {
      changes
          .add("Email: '${_originalValues['email']}' → '${newData['email']}'");
    }

    if (_originalValues['type'] != newData['type']) {
      changes.add("Type: ${_originalValues['type']} → ${newData['type']}");
    }

    if (_originalValues['type'] == 'TENANT' && newData['type'] == 'TENANT') {
      if (_originalValues['originalOwnerName'] !=
          newData['originalOwnerName']) {
        changes.add(
            "Original Owner Name: '${_originalValues['originalOwnerName']}' → '${newData['originalOwnerName']}'");
      }
      if (_originalValues['originalOwnerContact'] !=
          newData['originalOwnerContact']) {
        changes.add(
            "Original Owner Contact: '${_originalValues['originalOwnerContact']}' → '${newData['originalOwnerContact']}'");
      }
      if (_originalValues['originalOwnerEmail'] !=
          newData['originalOwnerEmail']) {
        changes.add(
            "Original Owner Email: '${_originalValues['originalOwnerEmail']}' → '${newData['originalOwnerEmail']}'");
      }
    }

    if (changes.isEmpty) return "No changes made";
    return changes.join("; ");
  }

  Future<void> _handleSave() async {
    setState(() => _isSaving = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final String blockLot =
          "${blockController.text.trim()} ${lotController.text.trim()}".trim();

      // Build the payload
      final Map<String, dynamic> updatedData = {
        "name": nameController.text.trim(),
        "blockLot": blockLot,
        "mobileNumber": contactController.text.trim(),
        "email": emailController.text.trim(),
        "type": selectedType?.toUpperCase(),
        "role":
            (widget.resident['role'] ?? "resident").toString().toLowerCase(),
      };

      // Add original owner fields if type is TENANT
      if (selectedType?.toUpperCase() == 'TENANT') {
        updatedData["originalOwnerName"] =
            originalOwnerNameController.text.trim();
        updatedData["originalOwnerContact"] =
            originalOwnerContactController.text.trim();
        updatedData["originalOwnerEmail"] =
            originalOwnerEmailController.text.trim().toLowerCase();
        updatedData["displayName"] =
            "${nameController.text.trim()} (Tenant of ${originalOwnerNameController.text.trim()})";
      } else {
        // If changing from TENANT to OWNER, clear original owner fields
        updatedData["originalOwnerName"] = "";
        updatedData["originalOwnerContact"] = "";
        updatedData["originalOwnerEmail"] = "";
        updatedData["displayName"] = nameController.text.trim();
      }

      // Prepare new data for audit comparison
      final Map<String, dynamic> newDataForAudit = {
        'name': updatedData['name'],
        'blockLot': updatedData['blockLot'],
        'mobileNumber': updatedData['mobileNumber'],
        'email': updatedData['email'],
        'type': updatedData['type'],
        'originalOwnerName': updatedData['originalOwnerName'] ?? '',
        'originalOwnerContact': updatedData['originalOwnerContact'] ?? '',
        'originalOwnerEmail': updatedData['originalOwnerEmail'] ?? '',
      };

      // Get changes description
      final changes = _getChangesDescription(newDataForAudit);

      if (changes != "No changes made") {
        // Log audit trail before saving
        // Using UPDATE action and USER entity (since resident is a type of user)
        await _logAudit(
          'UPDATE', // Changed from 'EDIT' to 'UPDATE' to match schema
          'USER', // Changed from 'RESIDENT' to 'USER' to match schema
          changes,
          entityId: widget.resident['_id'],
          entityName: widget.resident['name'],
        );
      }

      final response = await http.patch(
        Uri.parse(
            '${AppConfig.apiUrl}/auth/update-resident/${widget.resident['_id']}'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(updatedData),
      );

      if (response.statusCode == 200) {
        // Log success audit
        await _logAudit(
          'UPDATE',
          'USER',
          "Resident updated successfully. Changes: $changes",
          entityId: widget.resident['_id'],
          entityName: widget.resident['name'],
        );

        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Resident updated successfully!")),
          );
        }
      } else {
        final errorData = jsonDecode(response.body);

        // Log failure audit
        await _logAudit(
          'UPDATE',
          'USER',
          "Failed to update resident: ${errorData['message'] ?? 'Update failed'}",
          entityId: widget.resident['_id'],
          entityName: widget.resident['name'],
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text("Error: ${errorData['message'] ?? 'Update failed'}"),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint("Update Error: $e");

      // Log error audit
      await _logAudit(
        'UPDATE',
        'USER',
        "Network error while updating resident: $e",
        entityId: widget.resident['_id'],
        entityName: widget.resident['name'],
      );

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
        width: _showOriginalOwnerFields ? 700 : 600,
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
              const SizedBox(height: 10),
              const Text(
                "Update resident information below",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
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
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedType,
                                    isExpanded: true,
                                    items:
                                        ["OWNER", "TENANT"].map((String value) {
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
                                      setState(() {
                                        selectedType = newValue;
                                        _showOriginalOwnerFields =
                                            newValue == 'TENANT';
                                      });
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

                    // Original Owner Fields (only shown when type is TENANT)
                    if (_showOriginalOwnerFields) ...[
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
                              controller: originalOwnerNameController,
                              hint: "ENTER ORIGINAL OWNER FULL NAME",
                            ),
                            const SizedBox(height: 12),
                            _buildLabel("ORIGINAL OWNER CONTACT"),
                            const SizedBox(height: 8),
                            _buildInputBox(
                              controller: originalOwnerContactController,
                              hint: "09XXXXXXXXX",
                            ),
                            const SizedBox(height: 12),
                            _buildLabel("ORIGINAL OWNER EMAIL"),
                            const SizedBox(height: 8),
                            _buildInputBox(
                              controller: originalOwnerEmailController,
                              hint: "OWNER@EXAMPLE.COM",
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
              if (_showOriginalOwnerFields)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    "Note: Original owner information will be linked to this tenant.",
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
