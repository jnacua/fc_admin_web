import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart'; // Required for kIsWeb
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'config.dart';
import 'dart:convert';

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

  // Topic options
  final List<String> _topics = [
    "SPORTS",
    "GENERAL",
    "MAINTENANCE",
    "SECURITY",
    "EVENT",
    "ANNOUNCEMENT"
  ];

  // Audience options
  final List<String> _audiences = [
    "ALL RESIDENTS",
    "OWNERS ONLY",
    "TENANTS ONLY",
    "OFFICERS ONLY"
  ];

  // ================= AUDIT LOGGING HELPER =================
  Future<void> _logAudit(String action, String entity, String details,
      {String? entityId, String? entityName}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =
          prefs.getString('auth_token') ?? prefs.getString('jwt_token');

      // Get current user info for better audit trail
      final userName = prefs.getString('user_name') ?? 'Unknown User';
      final userRole = prefs.getString('user_role') ?? 'RESIDENT';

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
          'userName': userName,
          'userRole': userRole,
        }),
      );
      debugPrint("✅ Audit logged: $action - $entity");
    } catch (e) {
      debugPrint("❌ Audit log error: $e");
    }
  }

  /// --- PICK FILE (WEB & MOBILE COMPATIBLE) ---
  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      withData: true, // Crucial for Flutter Web to get bytes
    );

    if (result != null) {
      // Check file size (5MB limit)
      if (result.files.first.size > 5 * 1024 * 1024) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("File too large! Maximum size is 5MB."),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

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
          backgroundColor: Colors.orange,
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

      final String title = _titleController.text;
      final String content = _contentController.text;
      final String topic = selectedTopic!;
      final String audience = selectedAudience;

      // --- ADD TEXT FIELDS ---
      request.fields['title'] = title;
      request.fields['content'] = content;
      request.fields['topic'] = topic;
      request.fields['audience'] = audience;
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
        // Parse response to get created thread ID
        Map<String, dynamic> responseData = {};
        try {
          responseData = jsonDecode(response.body);
        } catch (e) {
          debugPrint("Could not parse response body: $e");
        }

        final String threadId = responseData['_id'] ?? responseData['id'] ?? '';

        // ✅ DETAILED AUDIT LOG
        final String details = '''
Created forum thread:
  • Title: "$title"
  • Topic: $topic
  • Audience: $audience
  • Content length: ${content.length} characters
  ${_fileName != null ? '• Has attachment: $_fileName' : '• No attachment'}
''';

        await _logAudit(
          'CREATE', // Using CREATE action from your schema
          'FORUM_THREAD', // Entity type - make sure this is in your schema enum
          details,
          entityId: threadId,
          entityName: title,
        );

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

        // Log failure audit
        await _logAudit(
          'CREATE',
          'FORUM_THREAD',
          "Failed to create forum thread: ${response.statusCode} - ${response.body}",
          entityName: _titleController.text,
        );

        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Submit Error: $e");

      // Log error audit
      await _logAudit(
        'CREATE',
        'FORUM_THREAD',
        "Error creating forum thread: ${e.toString()}",
        entityName: _titleController.text,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Error: ${e.toString().replaceAll('Exception: ', '')}",
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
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
              const SizedBox(height: 8),
              const Text(
                "Share your thoughts with the community",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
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
                      child: Row(
                        children: [
                          const Icon(Icons.attach_file,
                              size: 16, color: Colors.green),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              _fileName!,
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 16),
                            onPressed: () {
                              setState(() {
                                _fileName = null;
                                _selectedFile = null;
                                _webFileBytes = null;
                              });
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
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
          items: _topics
              .map((topic) => DropdownMenuItem(
                    value: topic,
                    child: Text(
                      topic,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ))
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
          items: _audiences
              .map((audience) => DropdownMenuItem(
                    value: audience,
                    child: Text(
                      audience,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ))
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
