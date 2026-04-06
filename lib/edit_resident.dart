import 'package:flutter/material.dart';

class EditResidentDialog extends StatelessWidget {
  const EditResidentDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: Colors.white,
      child: SizedBox(
        width: 600, // Fixed width for the modal
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // --- TITLE ---
              const Text(
                "EDIT RESIDENT",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 30),

              // --- FORM ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // NAME
                    _buildLabel("NAME"),
                    const SizedBox(height: 8),
                    _buildInputBox(hint: "ENTER NAME OF RESIDENT"),
                    const SizedBox(height: 16),

                    // ROW: BLOCK, LOT, TYPE
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // BLOCK
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("BLOCK:"),
                              const SizedBox(height: 8),
                              _buildInputBox(hint: "ENTER BLOCK"),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // LOT
                        Expanded(
                          flex: 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("LOT:"),
                              const SizedBox(height: 8),
                              _buildInputBox(hint: "ENTER LOT"),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        // TYPE (DROPDOWN)
                        Expanded(
                          flex: 2,
                          child: Container(
                            height: 48, 
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text("TYPE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black54)),
                                Icon(Icons.keyboard_arrow_down, color: Colors.black54),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // CONTACT NUMBER
                    _buildLabel("CONTACT NUMBER"),
                    const SizedBox(height: 8),
                    _buildInputBox(hint: "ENTER CONTACT NUMBER"),
                    const SizedBox(height: 16),

                    // EMAIL
                    _buildLabel("EMAIL"),
                    const SizedBox(height: 8),
                    _buildInputBox(hint: "ENTER EMAIL ADDRESS"),
                  ],
                ),
              ),
              const SizedBox(height: 40),

              // --- BOTTOM BUTTONS ---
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
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      child: const Text("CANCEL", style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(width: 20),
                  SizedBox(
                    width: 160,
                    height: 45,
                    child: ElevatedButton(
                      onPressed: () {
                        // TODO: Save Changes Logic
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63), // Teal
                        foregroundColor: Colors.white,
                        elevation: 2,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      child: const Text("SAVE CHANGES", style: TextStyle(fontWeight: FontWeight.w900)),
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

  // --- HELPER WIDGETS ---

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
    );
  }

  Widget _buildInputBox({required String hint}) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
      ),
      child: TextField(
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold, fontSize: 11),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
      ),
    );
  }
}