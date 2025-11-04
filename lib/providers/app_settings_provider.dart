// lib/providers/app_settings_provider.dart
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hss/services/database_helper.dart'; // DatabaseHelper import kiya gaya hai

class AppSettingsProvider with ChangeNotifier {
  static const String _companyNameKey = 'company_name';
  static const String _isAppLockedKey = 'is_app_locked';
  static const String _isFullModeUnlockedKey = 'is_full_mode_unlocked';
  static const String _fullModePassword = 'AliShaan'; // Hardcoded password as requested
  static const int _customerCountLockThreshold = 10; // 10 customers add hone par lock

  String? _companyName;
  bool _isAppLocked = false;
  bool _isFullModeUnlocked = false;

  String? get companyName => _companyName;
  bool get isAppLocked => _isAppLocked;
  bool get isFullModeUnlocked => _isFullModeUnlocked;

  AppSettingsProvider() {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _companyName = prefs.getString(_companyNameKey);
    _isAppLocked = prefs.getBool(_isAppLockedKey) ?? false;
    _isFullModeUnlocked = prefs.getBool(_isFullModeUnlockedKey) ?? false;

    // Agar full mode unlocked nahin hai, to customer count check karein
    if (!_isFullModeUnlocked) {
      final customerCount = await DatabaseHelper().getCustomersCount();
      if (customerCount >= _customerCountLockThreshold) {
        // Agar customer count threshold se zyada hai, aur app locked nahin hai, to lock karein
        if (!_isAppLocked) {
          await lockApp(); // App ko lock karein
        }
      } else {
        // Agar customer count threshold se kam hai, to ensure karein ki app locked nahin hai
        if (_isAppLocked) {
          _isAppLocked = false;
          await prefs.setBool(_isAppLockedKey, false);
        }
      }
    }
    notifyListeners();
  }

  Future<void> setCompanyName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_companyNameKey, name);
    _companyName = name;
    notifyListeners();
  }

  bool isCompanyNameSet() {
    return _companyName != null && _companyName!.isNotEmpty;
  }

  // Activate full mode with password
  Future<bool> activateFullMode(String password) async {
    if (password == _fullModePassword) {
      final prefs = await SharedPreferences.getInstance();
      _isFullModeUnlocked = true;
      _isAppLocked = false; // Unlock the app
      await prefs.setBool(_isFullModeUnlockedKey, true);
      await prefs.setBool(_isAppLockedKey, false);
      notifyListeners();
      return true;
    }
    return false;
  }

  // Lock the app (customer count ke hisaab se trigger hoga)
  Future<void> lockApp() async {
    final prefs = await SharedPreferences.getInstance();
    _isAppLocked = true;
    await prefs.setBool(_isAppLockedKey, true);
    notifyListeners();
  }

  // Customer count change hone par lock status update karein
  Future<void> updateLockStatusBasedOnCustomerCount() async {
    if (!_isFullModeUnlocked) {
      final customerCount = await DatabaseHelper().getCustomersCount();
      if (customerCount >= _customerCountLockThreshold) {
        if (!_isAppLocked) {
          await lockApp();
        }
      } else {
        // Agar customer count threshold se kam ho gaya hai, to unlock karein
        if (_isAppLocked) {
          _isAppLocked = false;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(_isAppLockedKey, false);
        }
      }
    }
    notifyListeners();
  }
}