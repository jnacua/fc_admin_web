import 'package:flutter/material.dart';

class SideNav extends StatelessWidget {
  final String activeRoute;

  const SideNav({super.key, required this.activeRoute});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      color: const Color(0xFF176F63), // Teal background
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Logo Section
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 12.0,
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'lib/assets/fcapplogo.jpg',
              fit: BoxFit.fitWidth,
            ),
          ),

          // Flexible Spacer 1
          const Spacer(flex: 1),

          // 2. Navigation Buttons
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NavButton(
                label: "DASHBOARD",
                route: '/dashboard',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "ANNOUNCEMENTS",
                route: '/announcements',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "PAYMENTS",
                route: '/payments',
                activeRoute: activeRoute,
              ),

              // --- FIXED: Changed '/facility' to '/facility_booking' ---
              _NavButton(
                label: "FACILITY BOOKING",
                route: '/facility_booking',
                activeRoute: activeRoute,
              ),

              _NavButton(
                label: "HOMEOWNERS",
                route: '/homeowners',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "ACCOUNTS",
                route: '/accounts',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "COMMUNITY",
                route: '/community',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "VEHICLES",
                route: '/vehicles',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "REPORTS",
                route: '/reports',
                activeRoute: activeRoute,
              ),
              _NavButton(
                label: "SETTINGS",
                route: '/settings',
                activeRoute: activeRoute,
              ),
            ],
          ),

          // Flexible Spacer 2
          const Spacer(flex: 2),

          // 3. Log Out Button
          _NavButton(
            label: "LOG OUT",
            route: '/login',
            activeRoute: '',
            isLogout: true,
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final String label;
  final String route;
  final String activeRoute;
  final bool isLogout;

  const _NavButton({
    super.key,
    required this.label,
    required this.route,
    required this.activeRoute,
    this.isLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SizedBox(
        height: 36,
        child: ElevatedButton(
          onPressed: () {
            if (isLogout) {
              Navigator.pushNamedAndRemoveUntil(
                context,
                '/login',
                (route) => false,
              );
            } else {
              if (ModalRoute.of(context)?.settings.name != route) {
                Navigator.pushReplacementNamed(context, route);
              }
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 2,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: EdgeInsets.zero,
          ),
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
          ),
        ),
      ),
    );
  }
}
