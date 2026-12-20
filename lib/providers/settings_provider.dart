import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/settings_model.dart';
import '../services/api_service.dart';
import 'core_providers.dart';

class SettingsNotifier extends Notifier<AppSettings> {
  static const _lowStockAlertsKey = 'low_stock_alerts';
  static const _lowStockThresholdKey = 'low_stock_threshold';
  static const _outOfStockAlertsKey = 'out_of_stock_alerts';
  static const _themeModeKey = 'theme_mode';
  static const _apiBaseUrlKey = 'api_base_url';

  @override
  AppSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final savedTheme = prefs.getString(_themeModeKey);
    final themeMode = switch (savedTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final savedUrl = prefs.getString(_apiBaseUrlKey);
    final apiBaseUrl = (savedUrl != null && savedUrl.isNotEmpty)
        ? ApiService.normalizeBaseUrl(savedUrl)
        : ApiService.defaultBaseUrl;

    return AppSettings(
      lowStockAlerts: prefs.getBool(_lowStockAlertsKey) ?? true,
      lowStockThreshold: prefs.getInt(_lowStockThresholdKey) ?? 5,
      outOfStockAlerts: prefs.getBool(_outOfStockAlertsKey) ?? true,
      themeMode: themeMode,
      apiBaseUrl: apiBaseUrl,
    );
  }

  Future<void> setLowStockAlerts(bool enabled) async {
    state = state.copyWith(lowStockAlerts: enabled);
    await ref.read(sharedPreferencesProvider).setBool(_lowStockAlertsKey, enabled);
  }

  Future<void> setLowStockThreshold(int threshold) async {
    final clamped = threshold.clamp(1, 999);
    state = state.copyWith(lowStockThreshold: clamped);
    await ref.read(sharedPreferencesProvider).setInt(_lowStockThresholdKey, clamped);
  }

  Future<void> setOutOfStockAlerts(bool enabled) async {
    state = state.copyWith(outOfStockAlerts: enabled);
    await ref.read(sharedPreferencesProvider).setBool(_outOfStockAlertsKey, enabled);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await ref.read(sharedPreferencesProvider).setString(_themeModeKey, value);
  }

  Future<void> setApiBaseUrl(String url) async {
    final normalized = ApiService.normalizeBaseUrl(url);
    if (normalized.isEmpty) return;
    state = state.copyWith(apiBaseUrl: normalized);
    await ref.read(sharedPreferencesProvider).setString(_apiBaseUrlKey, normalized);
    ref.read(apiServiceProvider).setBaseUrl(normalized);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
