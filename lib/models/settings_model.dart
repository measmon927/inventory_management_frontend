import 'package:flutter/material.dart';

class AppSettings {
  final bool lowStockAlerts;
  final int lowStockThreshold;
  final bool outOfStockAlerts;
  final ThemeMode themeMode;
  final String apiBaseUrl;

  const AppSettings({
    this.lowStockAlerts = true,
    this.lowStockThreshold = 5,
    this.outOfStockAlerts = true,
    this.themeMode = ThemeMode.system,
    required this.apiBaseUrl,
  });

  String get themeModeLabel {
    switch (themeMode) {
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'System';
    }
  }

  AppSettings copyWith({
    bool? lowStockAlerts,
    int? lowStockThreshold,
    bool? outOfStockAlerts,
    ThemeMode? themeMode,
    String? apiBaseUrl,
  }) {
    return AppSettings(
      lowStockAlerts: lowStockAlerts ?? this.lowStockAlerts,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      outOfStockAlerts: outOfStockAlerts ?? this.outOfStockAlerts,
      themeMode: themeMode ?? this.themeMode,
      apiBaseUrl: apiBaseUrl ?? this.apiBaseUrl,
    );
  }
}
