import 'package:flutter/material.dart';

// IMPORT YOUR SCREENS
import 'login_screen.dart';
import 'dashboard_screen.dart';
import 'announcements_screen.dart';
import 'payments_screen.dart';
import 'facility_booking_screen.dart';
import 'homeowners_screen.dart';
import 'accounts_screen.dart';
import 'community_screen.dart';
import 'vehicles_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Admin Panel',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176F63)),
        useMaterial3: true,
      ),

      // STARTING SCREEN
      initialRoute: '/login',

      // "NUCLEAR OPTION" FOR ZERO DELAY
      onGenerateRoute: (settings) {
        Widget page;

        // DEBUG: Print the route name to console so you can see what is being called
        // print("Navigating to: ${settings.name}");

        switch (settings.name) {
          case '/login':
            page = const LoginScreen();
            break;
          case '/dashboard':
            page = const DashboardScreen();
            break;
          case '/announcements':
            page = const AnnouncementsScreen();
            break;
          case '/payments':
            page = const PaymentsScreen();
            break;
          case '/facility_booking':
            page = const FacilityBookingScreen();
            break;
          case '/homeowners':
            page = const HomeownersScreen();
            break;
          case '/accounts':
            page = const AccountsScreen();
            break;
          case '/community':
            page = const CommunityScreen();
            break;
          case '/vehicles':
            page = const VehiclesScreen();
            break;
          case '/reports':
            page = const ReportsScreen();
            break;
          case '/settings':
            page = const SettingsScreen();
            break;

          // FALLBACK
          default:
            // If the route is unknown, it goes here.
            page = const LoginScreen();
        }

        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
        );
      },
    );
  }
}
