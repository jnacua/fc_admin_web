import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

class EditProfileDialog extends StatefulWidget {
  final Map<String, dynamic> resident; // Receive the existing data
  const EditProfileDialog({super.key, required this.resident});

  @override
  State<EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<EditProfileDialog> {
  // --- CONTROLLERS ---
  late TextEditingController _nameController;
  late TextEditingController _blockController; // ✅ Separated
  late TextEditingController _lotController; // ✅ Separated
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  String _selectedRole = "resident";
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.resident['name'] ?? "",
    );

    // ✅ Logic to split combined "B1 L1" into separate controllers
    String rawBlockLot = widget.resident['blockLot'] ?? "";
    List<String> parts = rawBlockLot.contains(' ')
        ? rawBlockLot.split(' ')
        : [rawBlockLot, ""];

    _blockController = TextEditingController(text: parts[0]);
    _lotController = TextEditingController(
      text: parts.length > 1 ? parts[1] : "",
    );

    _phoneController = TextEditingController(
      text: widget.resident['mobileNumber'] ?? "",
    );
    _emailController = TextEditingController(
      text: widget.resident['email'] ?? "",
    );

    String roleFromDb = (widget.resident['role'] ?? "resident")
        .toString()
        .toLowerCase();
    _selectedRole = (roleFromDb == "officer") ? "officer" : "resident";
  }

  @override
  void dispose() {
    _nameController.dispose();
    _blockController.dispose();
    _lotController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  // --- SAVE LOGIC ---
  Future<void> _updateProfile() async {
    setState(() => _isSaving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      final response = await http.patch(
        Uri.parse(
          '${AppConfig.apiUrl}/auth/update-resident/${widget.resident['_id']}',
        ),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          "name": _nameController.text.trim(),
          // ✅ Combine back into one string for the backend field 'blockLot'
          "blockLot":
              "${_blockController.text.trim()} ${_lotController.text.trim()}",
          "role": _selectedRole,
          "mobileNumber": _phoneController.text.trim(),
          "email": _emailController.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        if (!mounted) return;
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile updated successfully!")),
        );
      } else {
        final errorData = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${errorData['message'] ?? 'Failed to update'}",
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint("Update Profile Error: $e");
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
                "EDIT PROFILE",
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
                      controller: _nameController,
                      hint: "ENTER NAME",
                    ),
                    const SizedBox(height: 16),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // BLOCK BOX
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("BLOCK:"),
                              const SizedBox(height: 8),
                              _buildInputBox(
                                controller: _blockController,
                                hint: "BLOCK",
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // LOT BOX
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("LOT:"),
                              const SizedBox(height: 8),
                              _buildInputBox(
                                controller: _lotController,
                                hint: "LOT",
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        // ROLE DROPDOWN
                        Expanded(flex: 2, child: _buildRoleDropdown()),
                      ],
                    ),
                    const SizedBox(height: 16),

                    _buildLabel("CONTACT NUMBER"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      controller: _phoneController,
                      hint: "09XXXXXXXXX",
                    ),
                    const SizedBox(height: 16),

                    _buildLabel("EMAIL"),
                    const SizedBox(height: 8),
                    _buildInputBox(
                      controller: _emailController,
                      hint: "EMAIL ADDRESS",
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildButton(
                    "CANCEL",
                    Colors.grey[300]!,
                    Colors.black54,
                    () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 20),
                  _buildButton(
                    _isSaving ? "SAVING..." : "SAVE CHANGES",
                    const Color(0xFF176F63),
                    Colors.white,
                    _isSaving ? null : _updateProfile,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) => Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
  );

  Widget _buildInputBox({
    required TextEditingController controller,
    required String hint,
  }) {
    return Container(
      height: 40,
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
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
        ),
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }

  Widget _buildButton(String label, Color bg, Color fg, VoidCallback? onTap) {
    return SizedBox(
      width: 150,
      height: 45,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
    );
  }

  Widget _buildRoleDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel("ROLE"),
        const SizedBox(height: 8),
        Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(4),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: _selectedRole,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                size: 18,
                color: Colors.black54,
              ),
              items: const [
                DropdownMenuItem(
                  value: "resident",
                  child: Text(
                    "RESIDENT",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
                DropdownMenuItem(
                  value: "officer",
                  child: Text(
                    "OFFICER",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
              onChanged: (newValue) {
                if (newValue != null) setState(() => _selectedRole = newValue);
              },
            ),
          ),
        ),
      ],
    );
  }
}
