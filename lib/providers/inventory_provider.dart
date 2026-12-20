import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/category_model.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import 'auth_provider.dart';
import 'core_providers.dart';
import 'settings_provider.dart';

class SearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String value) => state = value;
  void clear() => state = '';
}

final inventorySearchQueryProvider =
    NotifierProvider<SearchQueryNotifier, String>(SearchQueryNotifier.new);

/// Null means "All", otherwise holds the selected Category ID.
class SelectedCategoryNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? categoryId) => state = categoryId;
}

final selectedCategoryFilterProvider =
    NotifierProvider<SelectedCategoryNotifier, int?>(
  SelectedCategoryNotifier.new,
);

enum NotificationKind { outOfStock, lowStock, stockUpdated, system }

class AppNotification {
  final String id;
  final NotificationKind kind;
  final String title;
  final String message;
  final DateTime timestamp;
  final int? productId;

  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.message,
    required this.timestamp,
    this.productId,
  });
}

class ActivityNotificationsNotifier extends Notifier<List<AppNotification>> {
  @override
  List<AppNotification> build() => const [];

  void addActivity({
    required NotificationKind kind,
    required String title,
    required String message,
    int? productId,
  }) {
    final item = AppNotification(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      kind: kind,
      title: title,
      message: message,
      timestamp: DateTime.now(),
      productId: productId,
    );
    state = [item, ...state].take(25).toList();
  }

  void clearAll() {
    state = const [];
  }
}

final activityNotificationsProvider =
    NotifierProvider<ActivityNotificationsNotifier, List<AppNotification>>(
  ActivityNotificationsNotifier.new,
);

/// Combines live low-stock / out-of-stock product alerts with recent activity.
final notificationsProvider = Provider<List<AppNotification>>((ref) {
  final settings = ref.watch(settingsProvider);
  if (!settings.lowStockAlerts && !settings.outOfStockAlerts) {
    return const [];
  }

  final products = ref.watch(productsProvider).value ?? const <Product>[];
  final threshold = settings.lowStockThreshold;
  final activity = ref.watch(activityNotificationsProvider);

  final list = <AppNotification>[];

  if (settings.outOfStockAlerts) {
    final outItems = products.where((p) => p.quantity <= 0).toList();
    if (outItems.isNotEmpty) {
      final previewNames = outItems.take(2).map((p) => p.name).join(', ');
      final extra = outItems.length > 2 ? ' +${outItems.length - 2} more' : '';
      list.add(
        AppNotification(
          id: 'out_of_stock_alert',
          kind: NotificationKind.outOfStock,
          title: 'Out of Stock Alert',
          message:
              '${outItems.length} product(s) out of stock: $previewNames$extra.',
          timestamp: DateTime.now(),
        ),
      );
    }
  }

  if (settings.lowStockAlerts) {
    final lowItems =
        products.where((p) => p.quantity > 0 && p.quantity <= threshold).toList();
    if (lowItems.isNotEmpty) {
      final previewNames = lowItems.take(2).map((p) => p.name).join(', ');
      final extra = lowItems.length > 2 ? ' +${lowItems.length - 2} more' : '';
      list.add(
        AppNotification(
          id: 'low_stock_alert',
          kind: NotificationKind.lowStock,
          title: 'Low Stock Alert',
          message:
              '${lowItems.length} product(s) running low (≤ $threshold): $previewNames$extra.',
          timestamp: DateTime.now(),
        ),
      );
    }
  }

  list.addAll(activity);
  return list;
});

class ExportedReportRecord {
  final String id;
  final String title;
  final String date;
  final int totalProducts;
  final int totalQuantity;
  final double totalValue;

  const ExportedReportRecord({
    required this.id,
    required this.title,
    required this.date,
    required this.totalProducts,
    required this.totalQuantity,
    required this.totalValue,
  });

  factory ExportedReportRecord.fromJson(Map<String, dynamic> json) {
    return ExportedReportRecord(
      id: '${json['id'] ?? ''}',
      title: '${json['title'] ?? 'Stock Report'}',
      date: '${json['date'] ?? ''}',
      totalProducts: int.tryParse('${json['totalProducts'] ?? 0}') ?? 0,
      totalQuantity: int.tryParse('${json['totalQuantity'] ?? 0}') ?? 0,
      totalValue: double.tryParse('${json['totalValue'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': date,
        'totalProducts': totalProducts,
        'totalQuantity': totalQuantity,
        'totalValue': totalValue,
      };
}

class ReportHistoryNotifier extends Notifier<List<ExportedReportRecord>> {
  static const _storageKey = 'exported_reports_history';

  @override
  List<ExportedReportRecord> build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .map((e) =>
                  ExportedReportRecord.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      } catch (_) {
        // Ignore malformed JSON.
      }
    }
    return const [];
  }

  Future<void> addReport({
    required String title,
    required int totalProducts,
    required int totalQuantity,
    required double totalValue,
  }) async {
    final now = DateTime.now();
    final dateStr =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final record = ExportedReportRecord(
      id: '${now.microsecondsSinceEpoch}',
      title: title,
      date: dateStr,
      totalProducts: totalProducts,
      totalQuantity: totalQuantity,
      totalValue: totalValue,
    );
    final updated = [record, ...state];
    state = updated;
    await ref
        .read(sharedPreferencesProvider)
        .setString(_storageKey, jsonEncode(updated.map((e) => e.toJson()).toList()));
  }
}

final reportHistoryProvider =
    NotifierProvider<ReportHistoryNotifier, List<ExportedReportRecord>>(
  ReportHistoryNotifier.new,
);

class ProductsNotifier extends AsyncNotifier<List<Product>> {
  @override
  FutureOr<List<Product>> build() async {
    final token = ref.watch(authProvider.select((auth) => auth.token));
    if (token == null || token.isEmpty) return const [];
    return ref.read(apiServiceProvider).getProducts();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(apiServiceProvider).getProducts(),
    );
  }

  Future<void> createProduct({
    required String name,
    required String quantity,
    required String price,
    String? description,
    int? categoryId,
    File? image,
  }) async {
    await ref.read(apiServiceProvider).createProduct(
          name: name,
          quantity: quantity,
          price: price,
          description: description,
          categoryId: categoryId,
          image: image,
        );
    ref.read(activityNotificationsProvider.notifier).addActivity(
          kind: NotificationKind.stockUpdated,
          title: 'Stock Updated',
          message: 'Added "$name" ($quantity units) to inventory.',
        );
    await refresh();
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
    final previousProduct =
        state.value?.where((p) => p.id == id).firstOrNull;
    final previousCategoryId = previousProduct?.categoryId;

    await ref.read(apiServiceProvider).updateProduct(
          id: id,
          name: name,
          quantity: quantity,
          price: price,
          description: description,
          categoryId: categoryId,
          image: image,
          removeImage: removeImage,
        );
    ref.read(activityNotificationsProvider.notifier).addActivity(
          kind: NotificationKind.stockUpdated,
          title: 'Stock Updated',
          message: 'Updated "$name" (Qty: $quantity).',
          productId: id,
        );
    await refresh();

    if (previousCategoryId != null && previousCategoryId != categoryId) {
      final updatedProducts = state.value ?? const <Product>[];
      await ref
          .read(categoriesProvider.notifier)
          .deleteEmptyCategories(updatedProducts);
    }
  }

  Future<void> adjustQuantity(Product product, int delta) async {
    final nextQty = (product.quantity + delta).clamp(0, 999999);
    if (nextQty == product.quantity) return;
    await updateProduct(
      id: product.id,
      name: product.name,
      quantity: '$nextQty',
      price: product.price.toStringAsFixed(2),
      description: product.description,
      categoryId: product.categoryId,
    );
  }

  Future<void> deleteProduct(int id) async {
    await ref.read(apiServiceProvider).deleteProduct(id);
    ref.read(activityNotificationsProvider.notifier).addActivity(
          kind: NotificationKind.system,
          title: 'Product Removed',
          message: 'Deleted product #$id from inventory.',
        );
    await refresh();

    final updatedProducts = state.value ?? const <Product>[];
    await ref
        .read(categoriesProvider.notifier)
        .deleteEmptyCategories(updatedProducts);
  }

  Future<void> deleteAllProducts() async {
    final current = state.value ?? await future;
    if (current.isEmpty) return;
    await ref
        .read(apiServiceProvider)
        .deleteAllProducts(current.map((p) => p.id).toList());
    ref.read(activityNotificationsProvider.notifier).addActivity(
          kind: NotificationKind.system,
          title: 'Inventory Cleared',
          message: 'All ${current.length} products were deleted.',
        );
    await refresh();

    final updatedProducts = state.value ?? const <Product>[];
    await ref
        .read(categoriesProvider.notifier)
        .deleteEmptyCategories(updatedProducts);
  }
}

final productsProvider =
    AsyncNotifierProvider<ProductsNotifier, List<Product>>(ProductsNotifier.new);

class CategoriesNotifier extends AsyncNotifier<List<Category>> {
  @override
  FutureOr<List<Category>> build() async {
    final token = ref.watch(authProvider.select((auth) => auth.token));
    if (token == null || token.isEmpty) return const [];
    return ref.read(apiServiceProvider).getCategories();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(apiServiceProvider).getCategories(),
    );
  }

  void _assertUniqueName(String name, {int? excludeId}) {
    final normalized = name.trim().toLowerCase();
    final existing = state.value ?? const <Category>[];
    final duplicate = existing.any(
      (c) => c.id != excludeId && c.name.trim().toLowerCase() == normalized,
    );
    if (duplicate) {
      throw ApiException('Category "${name.trim()}" already exists.');
    }
  }

  Future<void> createCategory({
    required String name,
    String? description,
    File? image,
  }) async {
    final trimmedName = name.trim();
    _assertUniqueName(trimmedName);
    await ref.read(apiServiceProvider).createCategory(
          name: trimmedName,
          description: description,
          image: image,
        );
    await refresh();
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    String? description,
    File? image,
  }) async {
    final trimmedName = name.trim();
    _assertUniqueName(trimmedName, excludeId: id);
    await ref.read(apiServiceProvider).updateCategory(
          id: id,
          name: trimmedName,
          description: description,
          image: image,
        );
    await refresh();
  }

  Future<void> deleteCategory(int id) async {
    await ref.read(apiServiceProvider).deleteCategory(id);
    if (ref.read(selectedCategoryFilterProvider) == id) {
      ref.read(selectedCategoryFilterProvider.notifier).select(null);
    }
    await refresh();
  }

  /// Automatically deletes any category that no longer contains any products.
  Future<void> deleteEmptyCategories(List<Product> products) async {
    final currentCategories = state.value ?? await future;
    if (currentCategories.isEmpty) return;

    final usedCategoryIds = products
        .map((p) => p.categoryId)
        .whereType<int>()
        .toSet();

    final emptyCategories = currentCategories
        .where((c) => !usedCategoryIds.contains(c.id))
        .toList();
    if (emptyCategories.isEmpty) return;

    final api = ref.read(apiServiceProvider);
    final selectedId = ref.read(selectedCategoryFilterProvider);

    for (final cat in emptyCategories) {
      try {
        await api.deleteCategory(cat.id);
        if (selectedId == cat.id) {
          ref.read(selectedCategoryFilterProvider.notifier).select(null);
        }
      } catch (_) {
        // Ignore individual delete failures so product actions remain smooth.
      }
    }

    await refresh();
  }
}

final categoriesProvider =
    AsyncNotifierProvider<CategoriesNotifier, List<Category>>(
  CategoriesNotifier.new,
);

class InventorySummary {
  final int totalUnits;
  final int totalItems;
  final int inStockCount;
  final int lowStockCount;
  final int outOfStockCount;
  final double totalValue;

  const InventorySummary({
    required this.totalUnits,
    required this.totalItems,
    required this.inStockCount,
    required this.lowStockCount,
    required this.outOfStockCount,
    required this.totalValue,
  });
}

/// Filters products by selected category pill AND search query.
final filteredProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(productsProvider);
  final query = ref.watch(inventorySearchQueryProvider).trim().toLowerCase();
  final selectedCategoryId = ref.watch(selectedCategoryFilterProvider);

  return productsAsync.whenData((products) {
    return products.where((product) {
      if (selectedCategoryId != null && product.categoryId != selectedCategoryId) {
        return false;
      }
      if (query.isEmpty) return true;
      final nameMatch = product.name.toLowerCase().contains(query);
      final codeMatch = product.displayCode.toLowerCase().contains(query);
      final descMatch = (product.description ?? '').toLowerCase().contains(query);
      return nameMatch || codeMatch || descMatch;
    }).toList();
  });
});

final lowStockProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(productsProvider);
  final threshold = ref.watch(settingsProvider.select((s) => s.lowStockThreshold));
  return productsAsync.whenData(
    (products) => products
        .where((p) => p.quantity > 0 && p.quantity <= threshold)
        .toList(),
  );
});

final outOfStockProductsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productsAsync = ref.watch(productsProvider);
  return productsAsync.whenData(
    (products) => products.where((p) => p.quantity <= 0).toList(),
  );
});

final inventorySummaryProvider = Provider<InventorySummary>((ref) {
  final products = ref.watch(productsProvider).value ?? const <Product>[];
  final threshold = ref.watch(settingsProvider.select((s) => s.lowStockThreshold));

  var totalUnits = 0;
  var inStockCount = 0;
  var lowStockCount = 0;
  var outOfStockCount = 0;
  var totalValue = 0.0;

  for (final product in products) {
    totalUnits += product.quantity;
    totalValue += product.quantity * product.price;

    switch (product.status(lowStockThreshold: threshold)) {
      case StockStatus.inStock:
        inStockCount++;
      case StockStatus.lowStock:
        lowStockCount++;
      case StockStatus.outOfStock:
        outOfStockCount++;
    }
  }

  return InventorySummary(
    totalUnits: totalUnits,
    totalItems: products.length,
    inStockCount: inStockCount,
    lowStockCount: lowStockCount,
    outOfStockCount: outOfStockCount,
    totalValue: totalValue,
  );
});
