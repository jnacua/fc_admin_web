import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/api_service.dart';
import 'config.dart';

class CreateAnnouncementDialog extends StatefulWidget {
  const CreateAnnouncementDialog({super.key});

  @override
  State<CreateAnnouncementDialog> createState() =>
      _CreateAnnouncementDialogState();
}

class _CreateAnnouncementDialogState extends State<CreateAnnouncementDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  String _selectedType = 'GENERAL';
  bool _isPublishing = false;
  PlatformFile? _pickedFile;

  final List<String> _types = ['GENERAL', 'EMERGENCY', 'EVENT', 'BILLINGS'];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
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
      debugPrint("✅ Audit logged: $details");
    } catch (e) {
      debugPrint("❌ Audit log error: $e");
    }
  }

  Future<void> _handleAttachFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );

      if (result != null && result.files.isNotEmpty) {
        if (result.files.first.size > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("File too large! Keep it under 5MB."),
              ),
            );
          }
          return;
        }

        setState(() {
          _pickedFile = result.files.first;
        });
      }
    } catch (e) {
      debugPrint("Error picking file: $e");
    }
  }

  Future<void> _handlePublish() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter both a Title and Content")),
      );
      return;
    }

    setState(() => _isPublishing = true);

    try {
      bool success = await ApiService.createAnnouncement(
        title: title,
        content: content,
        type: _selectedType,
        file: _pickedFile,
      );

      if (mounted) {
        setState(() => _isPublishing = false);

        if (success) {
          // ✅ DETAILED AUDIT LOG
          final String details = '''
Published announcement:
  • Title: "$title"
  • Type: $_selectedType
  • Content length: ${content.length} characters
  ${_pickedFile != null ? '• Has attachment: ${_pickedFile!.name} (${(_pickedFile!.size / 1024).toStringAsFixed(2)} KB)' : '• No attachment'}
''';

          await _logAudit(
            'CREATE',
            'ANNOUNCEMENT',
            details,
            entityName: title,
          );

          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Announcement published successfully!"),
              backgroundColor: Color(0xFF176F63),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Publish failed. Check server logs."),
              backgroundColor: Colors.redAccent,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPublishing = false);
        debugPrint("❌ Create Announcement Error: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            width: 500,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    "CREATE NEW ANNOUNCEMENT",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                const Text(
                  "TITLE",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _titleController,
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: "ENTER ANNOUNCEMENT TITLE",
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                const Text(
                  "CONTENT",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _contentController,
                  maxLines: 5,
                  style: const TextStyle(color: Colors.black),
                  decoration: InputDecoration(
                    hintText: "ENTER ANNOUNCEMENT CONTENT",
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                if (_pickedFile != null && _pickedFile!.bytes != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 15),
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: MemoryImage(_pickedFile!.bytes!),
                        fit: BoxFit.cover,
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        icon: const Icon(Icons.cancel, color: Colors.red),
                        onPressed: () => setState(() => _pickedFile = null),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: Colors.grey[100],
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedType,
                            isExpanded: true,
                            dropdownColor: Colors.white,
                            style: const TextStyle(color: Colors.black),
                            onChanged: (newValue) =>
                                setState(() => _selectedType = newValue!),
                            items: _types
                                .map(
                                  (val) => DropdownMenuItem(
                                    value: val,
                                    child: Text(val),
                                  ),
                                )
                                .toList(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: _pickedFile != null
                            ? const Color(0xFF176F63).withOpacity(0.1)
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _pickedFile != null
                              ? const Color(0xFF176F63)
                              : Colors.grey.shade300,
                        ),
                      ),
                      child: TextButton.icon(
                        onPressed: _handleAttachFile,
                        icon: Icon(
                          _pickedFile != null
                              ? Icons.check_circle
                              : Icons.attach_file,
                          color: _pickedFile != null
                              ? const Color(0xFF176F63)
                              : Colors.black54,
                          size: 20,
                        ),
                        label: Text(
                          _pickedFile != null ? "REPLACE" : "ATTACH",
                          style: TextStyle(
                            color: _pickedFile != null
                                ? const Color(0xFF176F63)
                                : Colors.black54,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("CANCEL"),
                    ),
                    const SizedBox(width: 15),
                    ElevatedButton(
                      onPressed: _isPublishing ? null : _handlePublish,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                      ),
                      child: _isPublishing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Text(
                              "PUBLISH",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
