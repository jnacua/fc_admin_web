import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart'; // Required for kIsWeb
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';

class CreateThreadDialog extends StatefulWidget {
  const CreateThreadDialog({super.key});

  @override
  State<CreateThreadDialog> createState() => _CreateThreadDialogState();
}

class _CreateThreadDialogState extends State<CreateThreadDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  // --- DROPDOWN STATE ---
  String? selectedTopic; // No default, forces user to pick
  String selectedAudience = "ALL RESIDENTS"; // Default value

  File? _selectedFile;
  Uint8List? _webFileBytes;
  String? _fileName;
  bool _isUploading = false;

  /// --- PICK FILE (WEB & MOBILE COMPATIBLE) ---
  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true, // Crucial for Flutter Web to get bytes
    );

    if (result != null) {
      setState(() {
        _fileName = result.files.single.name;
        if (kIsWeb) {
          _webFileBytes = result.files.single.bytes;
        } else {
          _selectedFile = File(result.files.single.path!);
        }
      });
    }
  }

  /// --- SUBMIT THREAD TO BACKEND (CLOUDINARY COMPATIBLE) ---
  Future<void> _submitThread() async {
    if (_titleController.text.isEmpty ||
        _contentController.text.isEmpty ||
        selectedTopic == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please fill in Title, Message, and select a Topic"),
        ),
      );
      return;
    }

    setState(() => _isUploading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      if (token == null || token.isEmpty) {
        throw Exception("Authentication token not found. Please log in again.");
      }

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.apiUrl}/forum/create'),
      );

      request.headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      });

      // --- ADD TEXT FIELDS ---
      request.fields['title'] = _titleController.text;
      request.fields['content'] = _contentController.text;
      request.fields['topic'] = selectedTopic!;
      request.fields['audience'] = selectedAudience;
      request.fields['postType'] = 'THREAD';

      // --- ATTACH FILE (Using 'image' key to match Cloudinary Backend) ---
      if (kIsWeb && _webFileBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'image', // ✅ Matches your backend Multer key
            _webFileBytes!,
            filename: _fileName,
          ),
        );
      } else if (_selectedFile != null) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'image', // ✅ Matches your backend Multer key
            _selectedFile!.path,
            filename: _fileName,
          ),
        );
      }

      var streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
      );
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 201 || response.statusCode == 200) {
        if (mounted) {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Thread Published Successfully!"),
              backgroundColor: Color(0xFF176F63),
            ),
          );
        }
      } else {
        debugPrint("Server Error (${response.statusCode}): ${response.body}");
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Submit Error: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${e.toString().replaceAll('Exception: ', '')}",
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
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
                "CREATE THREAD",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF176F63),
                ),
              ),
              const SizedBox(height: 30),
              _buildLabel("THREAD TITLE:"),
              const SizedBox(height: 8),
              _buildInputBox(hint: "ENTER TITLE", controller: _titleController),
              const SizedBox(height: 16),
              Row(
                children: [
                  // --- TOPIC DROPDOWN ---
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel("TOPIC:"),
                        const SizedBox(height: 8),
                        _buildTopicDropdown(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  // --- AUDIENCE DROPDOWN ---
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLabel("AUDIENCE:"),
                        const SizedBox(height: 8),
                        _buildAudienceDropdown(),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildLabel("MESSAGE:"),
              const SizedBox(height: 8),
              _buildInputBox(
                hint: "WRITE YOUR MESSAGE HERE...",
                maxLines: 6,
                controller: _contentController,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_fileName != null)
                    Expanded(
                      child: Text(
                        "File: $_fileName",
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    )
                  else
                    const SizedBox(),
                  SizedBox(
                    width: 140,
                    height: 35,
                    child: ElevatedButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(
                        Icons.attach_file,
                        size: 18,
                        color: Colors.black54,
                      ),
                      label: const Text(
                        "ATTACH FILE",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.black54,
                          fontSize: 10,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildActionButton(
                    text: "CANCEL",
                    color: Colors.grey[300]!,
                    textColor: Colors.black54,
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 20),
                  _buildActionButton(
                    text: _isUploading ? "PUBLISHING..." : "POST",
                    color: const Color(0xFF176F63),
                    textColor: Colors.white,
                    onPressed: _isUploading ? () {} : _submitThread,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- UI COMPONENTS ---

  Widget _buildLabel(String text) => Text(
    text,
    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
  );

  Widget _buildInputBox({
    required String hint,
    int maxLines = 1,
    required TextEditingController controller,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          hintText: hint,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 14,
          ),
        ),
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }

  Widget _buildTopicDropdown() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedTopic,
          hint: const Text(
            "SELECT TOPIC",
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Colors.black54,
            ),
          ),
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black54),
          items: ["SPORTS", "GENERAL", "MAINTENANCE", "SECURITY", "EVENT"]
              .map(
                (topic) => DropdownMenuItem(
                  value: topic,
                  child: Text(
                    topic,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )
              .toList(),
          onChanged: (val) => setState(() => selectedTopic = val),
        ),
      ),
    );
  }

  Widget _buildAudienceDropdown() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedAudience,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black54),
          items:
              ["ALL RESIDENTS", "OWNERS ONLY", "TENANTS ONLY", "OFFICERS ONLY"]
                  .map(
                    (audience) => DropdownMenuItem(
                      value: audience,
                      child: Text(
                        audience,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                  .toList(),
          onChanged: (val) => setState(() => selectedAudience = val!),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String text,
    required Color color,
    required Color textColor,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: 150,
      height: 45,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: textColor,
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
    );
  }
}
