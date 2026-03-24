// Create this file: lib/utils/localization_extension.dart
import 'package:flutter/material.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';
import 'package:get/get_navigation/src/snackbar/snackbar.dart';

extension LocalizationHelper on BuildContext {
  String translate(String key, paymentResult, {required SnackPosition snackPosition, required MaterialColor backgroundColor, required Color colorText, required Duration duration}) {
    return AppLocalizations.of(this)?.translate(key) ?? key;
  }
  
  AppLocalizations? get localizations => AppLocalizations.of(this);
}