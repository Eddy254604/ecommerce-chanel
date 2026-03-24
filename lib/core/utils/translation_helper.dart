import 'package:flutter/material.dart';
import 'package:ecommerce_eddy/shared/localization/app_localizations.dart';

String translate(BuildContext context, String key) {
  return AppLocalizations.of(context)?.translate(key) ?? key;
}