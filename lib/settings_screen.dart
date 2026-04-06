import 'package:flutter/material.dart';
import 'sidebar.dart'; 

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // State for Toggles
  bool enableNotifications = true;
  bool paymentAlert = false;
  bool vehicleAlert = false;
  bool reportAlert = false;
  bool systemMaintenance = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFE0E0E0),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. SIDEBAR
          const SideNav(activeRoute: '/settings'),

          // 2. MAIN CONTENT
          Expanded(
            child: Column(
              children: [
                _buildHeader(), 
                
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    // FIXED: Changed alignment to stretch so panels fill full height
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // --- LEFT PANEL: SYSTEM SETTINGS ---
                        Expanded(
                          flex: 5,
                          child: _buildSystemSettingsPanel(),
                        ),
                        
                        const SizedBox(width: 20),

                        // --- RIGHT PANEL: PROFILE SETTINGS ---
                        Expanded(
                          flex: 4,
                          child: _buildProfileSettingsPanel(),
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

  // ================= PANEL BUILDERS =================

  Widget _buildSystemSettingsPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF176F63), width: 4), // Teal Border
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "SYSTEM SETTINGS",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 24),

          // FIXED: Wrapped content in Expanded + SingleChildScrollView to prevent overflow
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // TOP ROW: AMOUNTS
                  Row(
                    children: [
                      Expanded(child: _buildAmountCard("SET AMOUNT / m³", "₱ 46.45")),
                      const SizedBox(width: 16),
                      Expanded(child: _buildAmountCard("SET MONTHLY DUES AMOUNT", "₱ 200.00")),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // TOGGLES LIST
                  _buildToggleRow(
                    "ENABLE NOTIFICATION", 
                    "TURN SYSTEM NOTIFICATION\nON / OFF", 
                    enableNotifications, 
                    (val) => setState(() => enableNotifications = val)
                  ),
                  const SizedBox(height: 12),
                  _buildToggleRow(
                    "MD PAYMENT ALERT", 
                    "NOTIFY WHEN RESIDENT PAYS\nOR MISSES A MONTHLY DUE", 
                    paymentAlert, 
                    (val) => setState(() => paymentAlert = val)
                  ),
                  const SizedBox(height: 12),
                  _buildToggleRow(
                    "VEHICLE REGISTRATION ALERT", 
                    "NOTIFY WHEN A NEW VEHICLE\nREGISTRATION IS SUBMITTED", 
                    vehicleAlert, 
                    (val) => setState(() => vehicleAlert = val)
                  ),
                  const SizedBox(height: 12),
                  _buildToggleRow(
                    "NEW REPORTS ALERT", 
                    "NOTIFY WHEN NEW REPORT IS\nSUBMITTED", 
                    reportAlert, 
                    (val) => setState(() => reportAlert = val)
                  ),
                  const SizedBox(height: 12),
                  _buildToggleRow(
                    "SYSTEM MAINTENANCE", 
                    "TEMPORARY DISABLES SYSTEM ACCESS\nFOR ALL USERS", 
                    systemMaintenance, 
                    (val) => setState(() => systemMaintenance = val)
                  ),
                  // Add extra padding at bottom for scrolling
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSettingsPanel() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF176F63), width: 4), // Teal Border
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "PROFILE SETTINGS",
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 24),

          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.black54),
              ),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // PROFILE IMAGE
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 2),
                        color: Colors.white,
                      ),
                      child: const Icon(Icons.person_outline, size: 60, color: Colors.black),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      child: const Text("UPLOAD IMAGE", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                    const SizedBox(height: 24),

                    // FORM FIELDS
                    _buildLabelInput("NAME:", ""),
                    const SizedBox(height: 12),
                    _buildLabelInput("EMAIL:", ""),
                    const SizedBox(height: 12),
                    _buildLabelInput("CONTACT #:", ""),
                    const SizedBox(height: 32),

                    // CHANGE PASSWORD SECTION
                    const Text("CHANGE PASSWORD", style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                    const SizedBox(height: 12),
                    _buildPasswordInput("ENTER NEW PASSWORD"),
                    const SizedBox(height: 12),
                    _buildPasswordInput("CONFIRM PASSWORD"),
                    const SizedBox(height: 16),
                    
                    ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF176F63),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                      ),
                      child: const Text("CHANGE PASSWORD", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= HELPER WIDGETS =================

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: const [
              Icon(Icons.settings_outlined, size: 40, color: Colors.black), 
              SizedBox(width: 12),
              Text("SETTINGS", style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.notifications_none, size: 30),
              const SizedBox(width: 20),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Row(
                  children: const [
                    Icon(Icons.account_circle_outlined, size: 28),
                    SizedBox(width: 8),
                    Text("ADMIN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAmountCard(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black54),
      ),
      child: Column(
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.black),
            ),
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleRow(String title, String subtitle, bool value, Function(bool) onChanged) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black54),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 10, color: Colors.black87)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: Colors.white,
            activeTrackColor: Colors.black,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildLabelInput(String label, String value) {
    return Row(
      children: [
        SizedBox(width: 80, child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12), textAlign: TextAlign.right)),
        const SizedBox(width: 12),
        Expanded(
          child: Container(
            height: 35,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: Colors.black54),
            ),
            child: const TextField(
              decoration: InputDecoration(
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordInput(String hint) {
    return Container(
      height: 35,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.black54),
      ),
      child: TextField(
        textAlign: TextAlign.center,
        obscureText: true,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}