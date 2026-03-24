import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageNotifier with ChangeNotifier {
  String _currentLanguage = 'en';

  String get currentLanguage => _currentLanguage;

  LanguageNotifier() {
    _loadLanguagePreference();
  }

  Future<void> _loadLanguagePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLanguage = prefs.getString('language') ?? 'en';
    
    // Only update and notify if the language actually changed
    if (_currentLanguage != savedLanguage) {
      _currentLanguage = savedLanguage;
      notifyListeners();
    }
  }

  Future<void> changeLanguage(String languageCode) async {
    if (_currentLanguage != languageCode) {
      _currentLanguage = languageCode;
      
      // Save to preferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('language', languageCode);
      
      // This is critical - notify listeners to rebuild the app
      notifyListeners();
      
      // Optional: Add a small delay to ensure the change is processed
      await Future.delayed(Duration(milliseconds: 50));
    }
  }
}