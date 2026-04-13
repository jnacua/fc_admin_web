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

// ✅ IMPORT THE WRAPPER
import 'main_wrapper.dart';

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

      initialRoute: '/login',

      onGenerateRoute: (settings) {
        Widget page;

        switch (settings.name) {
          case '/login':
            page = const LoginScreen();
            break;

          case '/dashboard':
            page = const MainWrapper(child: DashboardScreen());
            break;
          case '/announcements':
            page = const MainWrapper(child: AnnouncementsScreen());
            break;
          case '/payments':
            page = const MainWrapper(child: PaymentsScreen());
            break;
          case '/facility_booking':
            page = const MainWrapper(child: FacilityBookingScreen());
            break;
          case '/homeowners':
            page = const MainWrapper(child: HomeownersScreen());
            break;
          case '/accounts':
            page = const MainWrapper(child: AccountsScreen());
            break;
          case '/community':
            page = const MainWrapper(child: CommunityScreen());
            break;
          case '/vehicles':
            page = const MainWrapper(child: VehiclesScreen());
            break;
          case '/reports':
            page = const MainWrapper(child: ReportsScreen());
            break;
          case '/settings':
            page = const MainWrapper(child: SettingsScreen());
            break;

          default:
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
