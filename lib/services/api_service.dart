import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' hide Category;
import 'package:http/http.dart' as http;

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  final bool isNetworkError;
  final bool isUnauthorized;

  const ApiException(
    this.message, {
    this.statusCode,
    this.isNetworkError = false,
    this.isUnauthorized = false,
  });

  @override
  String toString() => message;
}

class LoginResult {
  final String token;
  final UserProfile user;

  const LoginResult({required this.token, required this.user});
}

class ApiService {
  static const Duration requestTimeout = Duration(seconds: 15);
  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) return normalizeBaseUrl(_envBaseUrl);
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }

  static String normalizeBaseUrl(String url) {
    var trimmed = url.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  final http.Client _client;
  final VoidCallback? onUnauthorized;
  String _baseUrl;
  String? _token;

  ApiService({
    http.Client? client,
    String? baseUrl,
    String? token,
    this.onUnauthorized,
  })  : _client = client ?? http.Client(),
        _baseUrl = normalizeBaseUrl(baseUrl ?? defaultBaseUrl),
        _token = token;

  String get baseUrl => _baseUrl;
  String? get token => _token;

  void setBaseUrl(String url) {
    final normalized = normalizeBaseUrl(url);
    if (normalized.isNotEmpty) {
      _baseUrl = normalized;
    }
  }

  void setToken(String? token) {
    _token = (token != null && token.isNotEmpty) ? token : null;
  }

  Map<String, String> get _headers => {
        'Accept': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Map<String, String> get imageAuthHeaders => {
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(
        'Connection timed out while reaching $_baseUrl. Check that your server is running.',
        isNetworkError: true,
      );
    } on SocketException {
      throw ApiException(
        'Unable to connect to $_baseUrl. Verify the server address and network.',
        isNetworkError: true,
      );
    } on http.ClientException catch (e) {
      throw ApiException(
        'Network error: ${e.message}',
        isNetworkError: true,
      );
    } on FormatException {
      throw const ApiException('Received an invalid response format from the server.');
    }
  }

  dynamic _decode(http.Response response, {bool triggerAuthExpiry = true}) {
    dynamic data;
    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = {'message': response.body};
      }
    }

    if (response.statusCode == 401) {
      if (triggerAuthExpiry) {
        onUnauthorized?.call();
      }
      final msg =
          _extractErrorMessage(data) ?? 'Session expired. Please sign in again.';
      throw ApiException(msg, statusCode: 401, isUnauthorized: true);
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final msg =
          _extractErrorMessage(data) ?? 'Request failed (${response.statusCode}).';
      throw ApiException(msg, statusCode: response.statusCode);
    }
    return data;
  }

  String? _extractErrorMessage(dynamic data) {
    if (data is! Map) return null;
    if (data['errors'] is Map) {
      final errors = data['errors'] as Map;
      for (final value in errors.values) {
        if (value is List && value.isNotEmpty) {
          return value.first.toString();
        }
        if (value != null) {
          return value.toString();
        }
      }
    }
    final raw = data['message'] ?? data['error'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return null;
  }

  LoginResult? _parseAuthResponse(
    dynamic decoded, {
    required String fallbackEmail,
    String? fallbackName,
  }) {
    if (decoded is! Map) return null;
    final data = Map<String, dynamic>.from(decoded);
    final nestedData = data['data'] is Map
        ? Map<String, dynamic>.from(data['data'] as Map)
        : null;

    final token = (data['token'] ??
            data['access_token'] ??
            nestedData?['token'] ??
            nestedData?['access_token'])
        ?.toString();

    if (token == null || token.isEmpty) return null;

    _token = token;
    final rawUser = data['user'] ?? nestedData?['user'];
    var user = rawUser is Map
        ? UserProfile.fromJson(
            Map<String, dynamic>.from(rawUser),
            fallbackEmail: fallbackEmail,
          )
        : UserProfile.fromEmail(fallbackEmail);
    if (fallbackName != null &&
        fallbackName.trim().isNotEmpty &&
        (rawUser is! Map || (rawUser['name'] == null && rawUser['username'] == null))) {
      user = user.copyWith(name: fallbackName.trim());
    }
    return LoginResult(token: token, user: user);
  }

  Future<LoginResult> login(String email, String password) async {
    return _guard(() async {
      final response = await _client
          .post(
            _uri('/users/login'),
            headers: const {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'email': email, 'password': password}),
          )
          .timeout(requestTimeout);

      final decoded = _decode(response, triggerAuthExpiry: false);
      final parsed = _parseAuthResponse(decoded, fallbackEmail: email);
      if (parsed == null) {
        final serverMsg = _extractErrorMessage(decoded);
        throw ApiException(
          serverMsg ?? 'Login response did not contain an access token.',
        );
      }
      return parsed;
    });
  }

  Future<void> register({
    required String username,
    required String email,
    required String password,
  }) async {
    await _guard(() async {
      final payload = jsonEncode({
        'name': username,
        'username': username,
        'email': email,
        'password': password,
        'password_confirmation': password,
      });
      const headers = {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      };

      var response = await _client
          .post(_uri('/users/register'), headers: headers, body: payload)
          .timeout(requestTimeout);

      if (response.statusCode == 404) {
        response = await _client
            .post(_uri('/register'), headers: headers, body: payload)
            .timeout(requestTimeout);
      }

      if (response.statusCode == 404) {
        response = await _client
            .post(_uri('/users'), headers: headers, body: payload)
            .timeout(requestTimeout);
      }

      _decode(response, triggerAuthExpiry: false);
    });
  }

  Future<void> testConnection() async {
    await _guard(() async {
      final response = await _client
          .get(_uri('/products'), headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (response.statusCode == 401 ||
          (response.statusCode >= 200 && response.statusCode < 300)) {
        return;
      }
      throw ApiException(
        'Server responded with HTTP ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    });
  }

  List<dynamic> _extractList(dynamic data, String key) {
    if (data is List) return data;
    if (data is Map && data[key] is List) return data[key] as List;
    if (data is Map && data['data'] is List) return data['data'] as List;
    throw ApiException('Unexpected API response. Expected "$key" list.');
  }

  Future<List<Product>> getProducts() async {
    return _guard(() async {
      final response = await _client
          .get(_uri('/products'), headers: _headers)
          .timeout(requestTimeout);
      final data = _decode(response);
      return _extractList(data, 'products')
          .map((e) => Product.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    });
  }

  Future<List<Category>> getCategories() async {
    return _guard(() async {
      final response = await _client
          .get(_uri('/categories'), headers: _headers)
          .timeout(requestTimeout);
      final data = _decode(response);
      return _extractList(data, 'categories')
          .map((e) => Category.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    });
  }

  Future<void> createProduct({
    required String name,
    required String quantity,
    required String price,
    String? description,
    int? categoryId,
    File? image,
  }) async {
    await _sendMultipart(
      path: '/products',
      fields: {
        'name': name,
        'quantity': quantity,
        'price': price,
        'description': ?description,
        if (categoryId != null) 'categoryid': '$categoryId',
      },
      image: image,
      imageField: 'image',
    );
  }

  Future<void> updateProduct({
    required int id,
    required String name,
    required String quantity,
    required String price,
    String? description,
    int? categoryId,
    File? image,
    bool removeImage = false,
  }) async {
    await _sendMultipart(
      path: '/products/$id',
      fields: {
        '_method': 'PUT',
        'name': name,
        'quantity': quantity,
        'price': price,
        'description': ?description,
        if (categoryId != null) 'categoryid': '$categoryId',
        if (removeImage && image == null) 'remove_image': '1',
      },
      image: image,
      imageField: 'image',
    );
  }

  Future<void> deleteProduct(int id) async {
    await _guard(() async {
      final response = await _client
          .delete(_uri('/products/$id'), headers: _headers)
          .timeout(requestTimeout);
      _decode(response);
    });
  }

  Future<void> deleteAllProducts(List<int> productIds) async {
    const chunkSize = 4;
    for (var i = 0; i < productIds.length; i += chunkSize) {
      final chunk = productIds.sublist(
        i,
        i + chunkSize > productIds.length ? productIds.length : i + chunkSize,
      );
      await Future.wait(chunk.map(deleteProduct));
    }
  }

  Future<void> createCategory({
    required String name,
    String? description,
    File? image,
  }) async {
    await _sendMultipart(
      path: '/categories',
      fields: {
        'name': name,
        'description': ?description,
      },
      image: image,
      imageField: 'image',
    );
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    String? description,
    File? image,
  }) async {
    await _sendMultipart(
      path: '/categories/$id',
      fields: {
        '_method': 'PUT',
        'name': name,
        'description': ?description,
      },
      image: image,
      imageField: 'image',
    );
  }

  Future<void> deleteCategory(int id) async {
    await _guard(() async {
      final response = await _client
          .delete(_uri('/categories/$id'), headers: _headers)
          .timeout(requestTimeout);
      _decode(response);
    });
  }

  Future<void> _sendMultipart({
    required String path,
    required Map<String, String> fields,
    File? image,
    required String imageField,
  }) async {
    await _guard(() async {
      final request = http.MultipartRequest('POST', _uri(path));
      request.headers.addAll(_headers);
      request.fields.addAll(fields);
      if (image != null) {
        request.files.add(await http.MultipartFile.fromPath(imageField, image.path));
      }
      final streamed = await request.send().timeout(requestTimeout);
      final response =
          await http.Response.fromStream(streamed).timeout(requestTimeout);
      _decode(response);
    });
  }

  String imageUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final cleanPath = path.startsWith('/') ? path.substring(1) : path;
    final hostBase = _baseUrl.endsWith('/api')
        ? _baseUrl.substring(0, _baseUrl.length - 4)
        : _baseUrl;
    if (cleanPath.startsWith('storage/')) {
      return '$hostBase/$cleanPath';
    }
    return '$hostBase/storage/$cleanPath';
  }

  void dispose() {
    _client.close();
  }
}
