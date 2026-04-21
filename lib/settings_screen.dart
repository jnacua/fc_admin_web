import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  // ✅ New Controllers for Billing Rates
  final TextEditingController _waterRateController = TextEditingController();
  final TextEditingController _monthlyDuesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadStoredSettings();
  }

  // ✅ Load values from SharedPreferences so they persist
  Future<void> _loadStoredSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _waterRateController.text = prefs.getString('water_rate') ?? "25.00";
      _monthlyDuesController.text = prefs.getString('monthly_dues') ?? "300.00";
    });
  }

  // ✅ Save values so Payment Screen can read them
  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('water_rate', _waterRateController.text);
    await prefs.setString('monthly_dues', _monthlyDuesController.text);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Rates and Preferences Published Successfully!"),
          backgroundColor: Color(0xFF176F63),
        ),
      );
    }
  }

  @override
  void dispose() {
    _adminNameController.dispose();
    _adminEmailController.dispose();
    _visionController.dispose();
    _waterRateController.dispose();
    _monthlyDuesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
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
                        _buildHeroSection(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 60,
                            horizontal: 20,
                          ),
                          constraints: const BoxConstraints(maxWidth: 900),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. BILLING RATES (NEW SECTION)
                              _buildWebSectionHeader("COMMUNITY BILLING RATES"),
                              const SizedBox(height: 10),
                              const Text(
                                "These values will automatically calculate totals in the Payments module.",
                                style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 25),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Water Rate (per m³)",
                                      _waterRateController,
                                      Icons.water_drop_outlined,
                                      prefixText: "₱ ",
                                    ),
                                  ),
                                  const SizedBox(width: 30),
                                  Expanded(
                                    child: _buildWebInputField(
                                      "Fixed Monthly Dues",
                                      _monthlyDuesController,
                                      Icons.home_work_outlined,
                                      prefixText: "₱ ",
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 50),
                              const Divider(),
                              const SizedBox(height: 50),

                              // 2. SYSTEM IDENTITY
                              _buildWebSectionHeader("SYSTEM MISSION & VISION"),
                              const SizedBox(height: 20),
                              _buildWebTextArea(
                                "Mission Statement",
                                _visionController,
                              ),

                              const SizedBox(height: 50),
                              const Divider(),
                              const SizedBox(height: 50),

                              // 3. ADMINISTRATIVE CONTACTS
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

                              // 4. SAVE ACTION
                              Center(
                                child: Column(
                                  children: [
                                    ElevatedButton(
                                      onPressed: _saveSettings,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF176F63,
                                        ),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 80,
                                          vertical: 25,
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
            "Configure billing rates and core identity of the FCAPP Ecosystem.",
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
    IconData icon, {
    String? prefixText,
  }) {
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
            prefixText: prefixText,
            prefixStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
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
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 25),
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
          // ✅ Removed Home, Support, and Leave buttons as requested
          const Text(
            "SYSTEM SETTINGS",
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 12,
              color: Color(0xFF176F63),
            ),
          ),
        ],
      ),
    );
  }
}
