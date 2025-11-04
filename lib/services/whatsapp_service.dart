// lib/services/whatsapp_service.dart
import 'package:flutter/material.dart';
import 'package:hss/models/customer.dart'; // Using Customer model directly
import 'package:hss/providers/app_settings_provider.dart'; // Import AppSettingsProvider
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

class WhatsAppService {
  // Generic helper to launch WhatsApp
  static Future<void> sendMessage(String phone, String msg) async {
    final url = Uri.parse(
        'https://wa.me/${phone.replaceAll(' ', '')}?text=${Uri.encodeComponent(msg)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    } else {
      throw 'Could not launch $url';
    }
  }

  static Future<void> makePhoneCall(String phone) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phone,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else {
      throw 'Could not launch $launchUri';
    }
  }

  /// Welcome message when a new customer is added
  static void sendWelcome(BuildContext context, Customer customer) {
    final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service'; // Get dynamic company name

    String msg =
        'Assalamualaikum!\n\n' // Added Assalamualaikum
        '$companyName\n\n' // Company name at the top
        'Dear ${customer.name},\n\n'
        'Welcome to $companyName! We are excited to have you as our valued customer.\n'
        'Your solar panel cleaning visit is scheduled for ${customer.visitDate} (${customer.shift} Shift) at ${customer.address}, ${customer.city}.\n'
        'Our supervisor, ${customer.supervisorName} (${customer.supervisorPhone}), will be in touch.\n\n'
        'Thank you for choosing $companyName for a brighter future!';
    sendMessage(customer.phone, msg);
  }

  // Reminder message for upcoming visit (This is the one for future visits)
  static void sendReminder(BuildContext context, Customer customer) {
    final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service'; // Get dynamic company name

    String msg =
        'Assalamualaikum!\n\n' // Added Assalamualaikum
        '$companyName\n\n' // Company name at the top
        'Dear ${customer.name},\n\n'
        'This is a friendly reminder from $companyName regarding your upcoming solar panel cleaning visit.\n'
        'Your visit is scheduled for ${customer.visitDate} (${customer.shift} Shift) at ${customer.address}, ${customer.city}.\n'
        'Please ensure easy access to your solar panels for our team.\n\n'
        'Thank you for your cooperation!\n'
        'Sincerely,\n$companyName';
    sendMessage(customer.phone, msg);
  }

  // Follow-up message after cleaning (This is the one you are referring to for Visit History)
  static void sendFollowUp(BuildContext context, Customer customer) {
    final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service'; // Get dynamic company name

    String msg =
        'Assalamualaikum!\n\n' // Added Assalamualaikum
        'Aap ne (${customer.lastCleanedDate ?? 'N/A'}) ko apne solar panels ki cleaning $companyName se karwai thi.\n' // Dynamic company name
        'Agar ab dobara cleaning ki zarurat mehsoos kar rahe hain to barah-e-karam hamein inform kar dein, taake hum aap ke liye new visit date schedule kar saken.\n\n'
        'Stay bright with $companyName.\n' // Dynamic company name
        'Thank you for trusting us!';
    sendMessage(customer.phone, msg);
  }

  // Generic visit details message (used in Visit History for current/scheduled visits)
  static void sendVisitDetails(BuildContext context, Customer customer) {
    final appSettings = Provider.of<AppSettingsProvider>(context, listen: false);
    final companyName = appSettings.companyName ?? 'Hassan Solar Service'; // Get dynamic company name

    String message =
        '*$companyName*\n\n' // Company name bold
        'Dear valued customer,\n' // Changed salutation
        'Shukriya ke aap ne $companyName se raabta kiya!\n' // Dynamic company name
        'Aapki solar panel cleaning ka visit schedule kar diya gaya hai:\n\n'
        'Date: ${DateFormat('dd MMMM yyyy').format(DateTime.parse(customer.visitDate))}\n' // Formatted date
        'Shift: ${customer.shift}\n'
        'City: ${customer.city}\n'
        'Supervisor: ${customer.supervisorName} (${customer.supervisorPhone})\n';
    
    if (customer.laborName != null && customer.laborName!.isNotEmpty) {
      message += 'Labor Name: ${customer.laborName},\n';
    }
    message += 'Charges: Rs. ${customer.charges.toStringAsFixed(0)}\n\n'
               'Hamari team aane se pehle aapko call kary gi.\n' // Changed text
               'Shukriya ham par bharosa karne ka!'; // Changed text
    sendMessage(customer.phone, message);
  }
}