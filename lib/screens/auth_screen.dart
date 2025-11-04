// lib/screens/auth_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:hss/providers/app_settings_provider.dart';
import 'package:hss/screens/dashboard_screen.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String? _errorMessage;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _unlockApp() async {
    if (_formKey.currentState!.validate()) {
      final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
      bool unlocked = await appSettings.activateFullMode(_passwordController.text.trim());

      if (unlocked) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('App unlocked! Welcome to Full Mode.')),
        );
        // Navigate to Dashboard and remove all previous routes
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const DashboardScreen()),
          (Route<dynamic> route) => false,
        );
      } else {
        setState(() {
          _errorMessage = 'Incorrect password. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final appSettings = Provider.of<AppSettingsProvider>(context);
    final bool isAppLocked = appSettings.isAppLocked; // Ab isAppLocked check karenge

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isAppLocked ? 'App Locked' : 'Unlock App', // Title change
          style: GoogleFonts.inter(fontWeight: FontWeight.bold),
        ),
        automaticallyImplyLeading: false, // No back button
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isAppLocked
                    ? 'You have added 10 or more customers. Please enter the password to unlock the full app.' // Message change
                    : 'Enter password to unlock the app.', // Fallback message if somehow not locked
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 18,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 40),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password',
                  hintText: 'Enter password to unlock',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  labelStyle: GoogleFonts.inter(color: Colors.white70),
                  hintStyle: GoogleFonts.inter(color: Colors.white54),
                ),
                style: GoogleFonts.inter(color: Colors.white),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Password cannot be empty';
                  }
                  return null;
                },
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10.0),
                  child: Text(
                    _errorMessage!,
                    style: GoogleFonts.inter(color: Colors.red, fontSize: 14),
                  ),
                ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _unlockApp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 5,
                  ),
                  child: Text(
                    'Unlock App',
                    style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}