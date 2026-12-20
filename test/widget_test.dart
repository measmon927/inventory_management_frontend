import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:inventory_management/main.dart';
import 'package:inventory_management/providers/core_providers.dart';
import 'package:inventory_management/providers/inventory_provider.dart';
import 'package:inventory_management/services/api_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Shows Login screen and navigates to Register screen',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const InventoryApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Login!'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Create Account'), findsOneWidget);

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsAtLeastNWidgets(2));
    expect(find.text('Username'), findsOneWidget);
  });

  testWidgets(
      'Register shows success popup and returns to Login screen instead of MainScreen',
      (tester) async {
    final prefs = await SharedPreferences.getInstance();
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/users/register') &&
          request.method == 'POST') {
        return http.Response(
          jsonEncode({
            'message': 'Registration successful',
            'token': 'should-not-auto-login',
            'user': {'id': 1, 'username': 'Mon Meas', 'email': 'mon@test.com'},
          }),
          201,
        );
      }
      return http.Response('{}', 404);
    });

    final api = ApiService(
      client: mockClient,
      baseUrl: 'http://localhost:8000/api',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiServiceProvider.overrideWithValue(api),
        ],
        child: const InventoryApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Create Account'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter your username'),
      'Mon Meas',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Enter your email'),
      'mon@test.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Create a password'),
      'password123',
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Create Account'));
    await tester.pumpAndSettle();

    expect(find.text('Registration Successful'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    // Back on Login screen (not MainScreen), so user enters email & password.
    expect(find.text('Login!'), findsOneWidget);
    expect(find.text('INVENTORY'), findsNothing);
  });

  testWidgets(
      'Renders MainScreen, ProductListScreen category filters, inline Add Category, and Notifications',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'test-token',
      'auth_user': jsonEncode({
        'name': 'Mon Meas',
        'email': 'meas9878k@gmail.com',
        'role': 'Owner',
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    final categoriesList = [
      {'id': 10, 'name': 'Keyboards'},
      {'id': 11, 'name': 'Accessories'},
    ];

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/products')) {
        return http.Response(
          jsonEncode({
            'products': [
              {
                'id': 1,
                'name': 'ForgeAnt F61PRO',
                'quantity': 20,
                'price': 15.0,
                'categoryid': 10,
              },
              {
                'id': 2,
                'name': 'Mouse Logitech M171',
                'quantity': 5,
                'price': 15.0,
                'categoryid': 11,
              },
              {
                'id': 3,
                'name': 'Heart Earbuds',
                'quantity': 0,
                'price': 15.0,
                'categoryid': 11,
              },
            ],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/categories') && request.method == 'GET') {
        return http.Response(
          jsonEncode({'categories': categoriesList}),
          200,
        );
      }
      if (request.url.path.endsWith('/categories') && request.method == 'POST') {
        categoriesList.add({'id': 12, 'name': 'Monitors'});
        return http.Response(jsonEncode({'id': 12, 'name': 'Monitors'}), 201);
      }
      return http.Response('{}', 404);
    });

    final apiService = ApiService(
      client: mockClient,
      baseUrl: 'http://localhost:8000/api',
      token: 'test-token',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          apiServiceProvider.overrideWithValue(apiService),
        ],
        child: const InventoryApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Main screen
    expect(find.text('INVENTORY'), findsOneWidget);
    expect(find.text('Product'), findsOneWidget);
    expect(find.text('Add Stock'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Setting'), findsOneWidget);

    // Open Notification screen from bell icon
    await tester.tap(find.byIcon(Icons.notifications_none_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Out of Stock Alert'), findsOneWidget);
    expect(find.text('Low Stock Alert'), findsOneWidget);

    // Back to MainScreen
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Open ProductListScreen
    await tester.tap(find.text('Product'));
    await tester.pumpAndSettle();

    expect(find.text('Stock Manager'), findsOneWidget);
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Keyboards'), findsOneWidget);
    expect(find.text('Accessories'), findsOneWidget);
    expect(find.text('+ Add'), findsOneWidget);
    expect(find.text('ForgeAnt F61PRO'), findsOneWidget);
    expect(find.text('Mouse Logitech M171'), findsOneWidget);
    expect(find.text('Heart Earbuds'), findsOneWidget);

    // Filter by Keyboards category
    await tester.tap(find.text('Keyboards'));
    await tester.pumpAndSettle();
    expect(find.text('ForgeAnt F61PRO'), findsOneWidget);
    expect(find.text('Mouse Logitech M171'), findsNothing);
    expect(find.text('Heart Earbuds'), findsNothing);

    // Open inline Add New Category dialog from + Add chip
    await tester.tap(find.text('+ Add'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Category'), findsOneWidget);

    // Duplicate category name (case-insensitive) should be rejected
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Category Name'),
      'keyboards',
    );
    await tester.tap(find.text('Save Category'));
    await tester.pumpAndSettle();
    expect(find.text('Category "keyboards" already exists'), findsOneWidget);
    expect(find.text('Add New Category'), findsOneWidget);

    // Unique category name should save and show Category Added popup
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Category Name'),
      'Monitors',
    );
    await tester.tap(find.text('Save Category'));
    await tester.pumpAndSettle();
    expect(find.text('Category Added'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Add New Category'), findsNothing);
    expect(find.text('Monitors'), findsOneWidget);

    // Back to All
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('Mouse Logitech M171'), findsOneWidget);

    // Tap product card to open ProductDetailScreen
    await tester.tap(find.text('ForgeAnt F61PRO'));
    await tester.pumpAndSettle();
    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('Unit Price'), findsOneWidget);
    expect(find.text('Total Value'), findsOneWidget);
    expect(find.text('Stock Quantity'), findsOneWidget);
    expect(find.text('Edit Product'), findsOneWidget);
    expect(find.text('Delete Product'), findsOneWidget);
  });

  test('ApiService triggers onUnauthorized on HTTP 401', () async {
    var unauthorizedCalled = false;
    final mockClient = MockClient(
        (_) async => http.Response('{"message":"Unauthenticated"}', 401));
    final api = ApiService(
      client: mockClient,
      baseUrl: 'http://localhost:8000/api',
      token: 'expired',
      onUnauthorized: () => unauthorizedCalled = true,
    );

    await expectLater(
      api.getProducts(),
      throwsA(
        isA<ApiException>()
            .having((e) => e.isUnauthorized, 'isUnauthorized', true),
      ),
    );
    expect(unauthorizedCalled, isTrue);
  });

  test('Auto-deletes categories when they have no products remaining', () async {
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});
    final prefs = await SharedPreferences.getInstance();

    final products = [
      {
        'id': 1,
        'name': 'Keyboard',
        'quantity': 5,
        'price': 20.0,
        'categoryid': 10,
      },
      {
        'id': 2,
        'name': 'Mouse',
        'quantity': 3,
        'price': 10.0,
        'categoryid': 11,
      },
    ];
    final categories = [
      {'id': 10, 'name': 'Keyboards'},
      {'id': 11, 'name': 'Accessories'},
    ];
    final deletedCategoryIds = <int>[];

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/products') && request.method == 'GET') {
        return http.Response(jsonEncode({'products': products}), 200);
      }
      if (request.url.path.endsWith('/products/1') && request.method == 'DELETE') {
        products.removeWhere((p) => p['id'] == 1);
        return http.Response('{}', 200);
      }
      if (request.url.path.endsWith('/categories') && request.method == 'GET') {
        return http.Response(jsonEncode({'categories': categories}), 200);
      }
      if (request.url.path.contains('/categories/') && request.method == 'DELETE') {
        final id = int.parse(request.url.path.split('/').last);
        deletedCategoryIds.add(id);
        categories.removeWhere((c) => c['id'] == id);
        return http.Response('{}', 200);
      }
      return http.Response('{}', 404);
    });

    final api = ApiService(
      client: mockClient,
      baseUrl: 'http://localhost:8000/api',
      token: 'test-token',
    );

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        apiServiceProvider.overrideWithValue(api),
      ],
    );
    addTearDown(container.dispose);

    await container.read(productsProvider.future);
    await container.read(categoriesProvider.future);

    container.read(selectedCategoryFilterProvider.notifier).select(10);

    await container.read(productsProvider.notifier).deleteProduct(1);

    expect(deletedCategoryIds, [10]);
    final remainingCategories = container.read(categoriesProvider).value!;
    expect(remainingCategories.map((c) => c.id), [11]);
    expect(container.read(selectedCategoryFilterProvider), isNull);
  });
}
