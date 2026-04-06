import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'services/api_service.dart';

class CreateAnnouncementDialog extends StatefulWidget {
  const CreateAnnouncementDialog({super.key});

  @override
  State<CreateAnnouncementDialog> createState() =>
      _CreateAnnouncementDialogState();
}

class _CreateAnnouncementDialogState extends State<CreateAnnouncementDialog> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  // State variables
  String _selectedType = 'GENERAL';
  bool _isPublishing = false;
  PlatformFile? _pickedFile;

  // List of announcement types
  final List<String> _types = ['GENERAL', 'EMERGENCY', 'EVENT', 'BILLINGS'];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // Opens file explorer and captures file data
  Future<void> _handleAttachFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true, // Crucial for bytes access
      );

      if (result != null && result.files.isNotEmpty) {
        // Check file size (Render Free Tier/Multer standard limit is often 5MB)
        if (result.files.first.size > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("File is too large! Please keep it under 5MB."),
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

  // Sends the announcement data to the ApiService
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
      // We pass the data to ApiService.
      // NOTE: ApiService should have a .timeout() internally to handle Render wake-up
      bool success = await ApiService.createAnnouncement(
        title: title,
        content: content,
        type: _selectedType,
        file: _pickedFile,
      );

      if (mounted) {
        setState(() => _isPublishing = false);

        if (success) {
          Navigator.pop(context, true); // Returns true to refresh the main list
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Announcement published successfully!"),
              backgroundColor: Color(0xFF176F63),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "Publish failed. The server might be waking up—please try once more in 30 seconds.",
              ),
              backgroundColor: Colors.redAccent,
              duration: Duration(seconds: 5),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isPublishing = false);
        debugPrint("❌ Create Announcement Error: $e");
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Network error. Check if your backend is online."),
          ),
        );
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
                    hintStyle: const TextStyle(color: Colors.grey),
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
                    hintStyle: const TextStyle(color: Colors.grey),
                    filled: true,
                    fillColor: Colors.grey[100],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 15),

                // IMAGE PREVIEW SECTION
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
                            onChanged: (newValue) {
                              if (newValue != null) {
                                setState(() => _selectedType = newValue);
                              }
                            },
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
                    // ATTACH BUTTON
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
                      child: const Text(
                        "CANCEL",
                        style: TextStyle(color: Colors.grey),
                      ),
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
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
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
