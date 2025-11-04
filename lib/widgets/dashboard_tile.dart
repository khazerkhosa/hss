// lib/widgets/dashboard_tile.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DashboardTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color iconBackgroundColor; // Background color for the icon circle
  final VoidCallback onTap;
  final String? countText; // Optional parameter for displaying count
  final Widget? trailingWidget; // For the eye icon or any other widget

  const DashboardTile({
    super.key,
    required this.title,
    required this.icon,
    required this.iconBackgroundColor,
    required this.onTap,
    this.countText,
    this.trailingWidget,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container( // Using Container for neumorphic effect
        // Tile ki width ko screen width ka 90% set kiya gaya hai, padding ke liye
        width: MediaQuery.of(context).size.width * 0.9,
        padding: const EdgeInsets.all(20), // Padding badhaya gaya hai
        decoration: BoxDecoration(
          color: const Color(0xFF2E2E2E), // Dark background for neumorphism
          borderRadius: BorderRadius.circular(20), // Rounded corners thode bade kiye gaye hain
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.7), // Shadow ko dark aur prominent kiya gaya hai
              offset: const Offset(6, 6), // Offset badhaya gaya hai
              blurRadius: 12, // Blur radius badhaya gaya hai
              spreadRadius: 2, // Spread radius badhaya gaya hai
            ),
            BoxShadow(
              color: Colors.white.withOpacity(0.08), // Light shadow ko bhi thoda badhaya gaya hai
              offset: const Offset(-6, -6), // Offset badhaya gaya hai
              blurRadius: 12, // Blur radius badhaya gaya hai
              spreadRadius: 2, // Spread radius badhaya gaya hai
            ),
          ],
        ),
        child: Stack( // Stack use kiya gaya hai trailing widget ko position karne ke liye
          children: [
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 30, // Icon circle ka size badhaya gaya hai
                    backgroundColor: iconBackgroundColor,
                    child: Icon(
                      icon,
                      size: 35, // Icon ka size badhaya gaya hai
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 15), // Icon aur title ke beech space badhaya gaya hai
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 20, // Font size for title badhaya gaya hai
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  // Data/number below title (if available)
                  if (countText != null && countText!.isNotEmpty) ...[
                    const SizedBox(height: 8), // Space between title and count
                    Text(
                      countText!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 16, // Font size for count badhaya gaya hai
                        fontWeight: FontWeight.bold,
                        color: Colors.white70, // Slightly subdued color for count
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Trailing widget (e.g., eye icon) at top-right
            if (trailingWidget != null)
              Positioned(
                top: 8, // Adjust position as needed
                right: 8, // Adjust position as needed
                child: trailingWidget!,
              ),
          ],
        ),
      ),
    );
  }
}