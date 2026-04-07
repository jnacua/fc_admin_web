import 'package:flutter/material.dart';
import 'services/api_service.dart';

class EditResidentDialog extends StatefulWidget {
  final Map<String, dynamic> resident;

  const EditResidentDialog({super.key, required this.resident});

  @override
  State<EditResidentDialog> createState() => _EditResidentDialogState();
}

class _EditResidentDialogState extends State<EditResidentDialog> {
  // Define Controllers
  late TextEditingController nameController;
  late TextEditingController blockController;
  late TextEditingController lotController;
  late TextEditingController contactController;
  late TextEditingController emailController;
  String? selectedType;

  @override
  void initState() {
    super.initState();
    // Pre-fill the controllers with existing data
    nameController = TextEditingController(text: widget.resident['name'] ?? '');

    // Splitting Block and Lot logic
    String blockLot = widget.resident['blockLot'] ?? '';
    List<String> parts = blockLot.split(' ');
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

    // Ensure the initial type matches the dropdown case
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
    // We use .trim() to ensure no accidental spaces break the database validation
    final updatedData = {
      "name": nameController.text.trim(),
      "blockLot": "${blockController.text.trim()} ${lotController.text.trim()}",
      "mobileNumber": contactController.text.trim(),
      "email": emailController.text.trim(),
      "type": selectedType
          ?.toUpperCase(), // Force uppercase to match Mongoose Enum
    };

    // Call your API Service
    bool success = await ApiService.updateUser(
      widget.resident['_id'],
      updatedData,
    );

    if (success) {
      if (mounted) {
        Navigator.pop(
          context,
          true,
        ); // Return true to trigger refresh in HomeownersScreen
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to update resident info.")),
        );
      }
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
                      onPressed: _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      child: const Text(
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
