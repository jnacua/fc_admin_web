import 'package:flutter/material.dart';
import 'sidebar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _adminNameController = TextEditingController(
    text: "Admin User",
  );
  final TextEditingController _adminEmailController = TextEditingController(
    text: "admin@fcapp.com",
  );
  final TextEditingController _visionController = TextEditingController(
    text:
        "Empowering our community through seamless digital accessibility and reliable service management.",
  );

  @override
  void dispose() {
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _visionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Pure white background for website feel
      body: Row(
        children: [
          const SideNav(activeRoute: '/settings'),
          Expanded(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        // --- HERO SECTION ---
                        _buildHeroSection(),

                        // --- CONTENT SECTION ---
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 60,
                            horizontal: 20,
                          ),
                          constraints: const BoxConstraints(maxWidth: 900),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. SYSTEM IDENTITY (REPLACING RATES)
                              _buildWebSectionHeader("SYSTEM MISSION & VISION"),
                              const SizedBox(height: 20),
                              _buildWebTextArea(
                                "Mission Statement",
                                _visionController,
                              ),

                              const SizedBox(height: 50),
                              const Divider(),
                              const SizedBox(height: 50),

                              // 2. ADMINISTRATIVE CONTACTS
                              _buildWebSectionHeader(
                                "CONTACT & SUPPORT IDENTITY",
                              ),
                              const SizedBox(height: 20),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Primary Contact Person",
                                      _adminNameController,
                                      Icons.person_outline,
                                    ),
                                  ),
                                  const SizedBox(width: 30),
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Support Email",
                                      _adminEmailController,
                                      Icons.mail_outline,
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 80),

                              // 3. FOOTER STYLE SAVE ACTION
                              Center(
                                child: Column(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              "Website Preferences Saved",
                                            ),
                                          ),
                                        );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF176F63,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 60,
                                          vertical: 22,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            5,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                      child: const Text(
                                        "PUBLISH CHANGES",
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 2,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    const Text(
                                      "Last updated: April 2026",
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 80),
      color: const Color(0xFF176F63),
      child: Column(
        children: [
          const Text(
            "PREFERENCES",
            style: TextStyle(
              color: Colors.white,
              fontSize: 42,
              fontWeight: FontWeight.w900,
              letterSpacing: 8,
            ),
          ),
          const SizedBox(height: 10),
          Container(height: 4, width: 60, color: Colors.white),
          const SizedBox(height: 20),
          Text(
            "Configure the core identity of the FCAPP Digital Ecosystem.",
            style: TextStyle(
              color: Colors.white.withOpacity(0.8),
              fontSize: 16,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: Colors.black,
        letterSpacing: 2,
      ),
    );
  }

  Widget _buildWebInputField(
    String label,
    TextEditingController controller,
    IconData icon,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20, color: Colors.black54),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Colors.black12),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: Color(0xFF176F63), width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWebTextArea(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: controller,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: "Enter mission statement...",
            fillColor: const Color(0xFFFBFBFB),
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "ADMIN PORTAL",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
              fontSize: 12,
            ),
          ),
          Row(
            children: const [
              Text(
                "Home",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              SizedBox(width: 30),
              Text(
                "Support",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
              SizedBox(width: 30),
              Icon(Icons.logout, size: 18),
            ],
          ),
        ],
      ),
    );
  }
}
