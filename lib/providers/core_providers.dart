import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import 'auth_provider.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden at app startup');
});

final apiServiceProvider = Provider<ApiService>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final savedBaseUrl = prefs.getString('api_base_url');
  final savedToken = prefs.getString('auth_token');

  final service = ApiService(
    baseUrl: (savedBaseUrl != null && savedBaseUrl.isNotEmpty)
        ? savedBaseUrl
        : ApiService.defaultBaseUrl,
    token: savedToken,
    onUnauthorized: () {
      ref.read(authProvider.notifier).handleUnauthorized();
    },
  );

  ref.onDispose(service.dispose);
  return service;
});
