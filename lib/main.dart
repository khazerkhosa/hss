// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart'; // Correct import for Provider
import 'package:hss/screens/dashboard_screen.dart';
import 'package:hss/screens/company_setup_screen.dart';
import 'package:hss/providers/app_settings_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hss/screens/auth_screen.dart'; // AuthScreen import kiya gaya hai

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider<AppSettingsProvider>( // Specify type for ChangeNotifierProvider
      create: (context) => AppSettingsProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppSettingsProvider>( // Correct usage of Consumer
      builder: (context, appSettings, child) {
        Widget initialScreen;

        // Pehle check karein ki company name set hai ya nahin
        if (!appSettings.isCompanyNameSet()) {
          initialScreen = const CompanySetupScreen();
        }
        // Agar full mode unlocked nahin hai aur app locked hai (customer count ki wajah se)
        else if (!appSettings.isFullModeUnlocked && appSettings.isAppLocked) {
          initialScreen = const AuthScreen(); // AuthScreen par redirect karein
        }
        // Warna, DashboardScreen par jayein
        else {
          initialScreen = const DashboardScreen();
        }

        return MaterialApp(
          title: appSettings.companyName ?? 'Hassan Solar Service',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            // Solar panel jaisa primary color (dark blue/indigo)
            primaryColor: const Color(0xFF2C3E50), // Darker blue, like solar panels
            primarySwatch: MaterialColor(
              0xFF2C3E50,
              <int, Color>{
                50: Color(0xFFE3E7EB),
                100: Color(0xFFB9C4CE),
                200: Color(0xFF8DA0B2),
                300: Color(0xFF627C95),
                400: Color(0xFF426280),
                500: Color(0xFF2C3E50), // Main color
                600: Color(0xFF27384A),
                700: Color(0xFF21303F),
                800: Color(0xFF1B2834),
                900: Color(0xFF152029),
              },
            ),
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF1A1A1A), // Thoda aur dark background
            appBarTheme: AppBarTheme(
              backgroundColor: const Color(0xFF2C3E50), // AppBar color matching primary
              foregroundColor: Colors.white,
              elevation: 0,
              titleTextStyle: GoogleFonts.inter(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            cardTheme: const CardThemeData(
              color: Color(0xFF2E2E2E), // Cards ka color wahi rakha hai, but shadows se 3D effect aayega
              elevation: 5,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.all(Radius.circular(15)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.white.withOpacity(0.1),
              labelStyle: GoogleFonts.inter(color: Colors.white70),
              hintStyle: GoogleFonts.inter(color: Colors.white54),
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).primaryColor, // Ab yeh naye primaryColor ko use karega
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.white70,
                textStyle: GoogleFonts.inter(fontSize: 14),
              ),
            ),
            textTheme: TextTheme(
              bodyLarge: GoogleFonts.inter(color: Colors.white),
              bodyMedium: GoogleFonts.inter(color: Colors.white),
              titleMedium: GoogleFonts.inter(color: Colors.white),
              titleSmall: GoogleFonts.inter(color: Colors.white),
            ),
            iconTheme: const IconThemeData(
              color: Colors.white,
            ),
          ),
          home: initialScreen,
        );
      },
    );
  }
}