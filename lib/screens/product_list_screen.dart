import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/core_providers.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'add_product_screen.dart';
import 'product_detail_screen.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({super.key});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();
  final Set<int> _updatingIds = {};

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(inventorySearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    await Future.wait([
      ref.read(productsProvider.notifier).refresh(),
      ref.read(categoriesProvider.notifier).refresh(),
    ]);
  }

  Future<void> _adjustQuantity(Product product, int delta) async {
    if (_updatingIds.contains(product.id)) return;
    if (product.quantity + delta < 0) return;

    setState(() => _updatingIds.add(product.id));
    try {
      await ref.read(productsProvider.notifier).adjustQuantity(product, delta);
    } catch (e) {
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: 'Update Failed',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _updatingIds.remove(product.id));
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showStockConfirmDialog(
      context: context,
      title: 'Delete Product?',
      message:
          'Remove "${product.name}" from your inventory? This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    try {
      await ref.read(productsProvider.notifier).deleteProduct(product.id);
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: true,
          title: 'Product Deleted',
          message: '"${product.name}" has been removed from inventory.',
        );
      }
    } catch (e) {
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: 'Delete Failed',
          message: e.toString(),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final filteredAsync = ref.watch(filteredProductsProvider);
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final selectedCatId = ref.watch(selectedCategoryFilterProvider);
    final threshold = ref.watch(
      settingsProvider.select((s) => s.lowStockThreshold),
    );
    final api = ref.watch(apiServiceProvider);
    final query = ref.watch(inventorySearchQueryProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Stock Manager'),
        actions: [
          IconButton(
            tooltip: 'Add Product',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AddProductScreen()),
              );
            },
            icon: Icon(Icons.add_circle_outline_rounded, color: c.primary),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Product Box
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border, width: 1.3),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: c.textSecondary, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (v) => ref
                          .read(inventorySearchQueryProvider.notifier)
                          .setQuery(v),
                      style: TextStyle(fontSize: 15, color: c.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Search Product...',
                        hintStyle: TextStyle(
                          fontSize: 15,
                          color: c.textSecondary,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  if (query.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _searchController.clear();
                        ref.read(inventorySearchQueryProvider.notifier).clear();
                      },
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: c.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Category filter bar: [All], [Category1], [Category2], ...
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _CategoryChipPill(
                  label: 'All',
                  selected: selectedCatId == null,
                  onTap: () => ref
                      .read(selectedCategoryFilterProvider.notifier)
                      .select(null),
                ),
                for (final cat in categories) ...[
                  const SizedBox(width: 8),
                  _CategoryChipPill(
                    label: cat.name,
                    selected: selectedCatId == cat.id,
                    onTap: () => ref
                        .read(selectedCategoryFilterProvider.notifier)
                        .select(cat.id),
                  ),
                ],
                const SizedBox(width: 8),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Product cards list
          Expanded(
            child: RefreshIndicator(
              color: c.primary,
              onRefresh: _refresh,
              child: filteredAsync.when(
                loading: () =>
                    Center(child: CircularProgressIndicator(color: c.primary)),
                error: (err, _) =>
                    ErrorStateView(message: err.toString(), onRetry: _refresh),
                data: (products) {
                  if (products.isEmpty) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 90),
                        Center(
                          child: Column(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 46,
                                color: c.textSecondary,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'No products found',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                selectedCatId != null || query.isNotEmpty
                                    ? 'Try another category or search term.'
                                    : 'Tap + to add your first product.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (_, index) {
                      final p = products[index];
                      final status = p.status(lowStockThreshold: threshold);
                      final isBusy = _updatingIds.contains(p.id);

                      return ElevatedSurfaceCard(
                        borderRadius: 16,
                        padding: const EdgeInsets.all(14),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProductDetailScreen(
                                productId: p.id,
                                initialProduct: p,
                              ),
                            ),
                          );
                        },
                        child: Column(
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ProductImageBox(
                                  imageUrl: api.imageUrl(p.imagePath),
                                  headers: api.imageAuthHeaders,
                                  size: 76,
                                  borderRadius: 12,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                          color: c.textPrimary,
                                          height: 1.25,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '\$${p.price.toStringAsFixed(2)}',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: c.green,
                                        ),
                                      ),
                                      if (status == StockStatus.lowStock) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.warning_amber_rounded,
                                              size: 16,
                                              color: c.orange,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              'Low Stock',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: c.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ] else if (status ==
                                          StockStatus.outOfStock) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          children: [
                                            Icon(
                                              Icons.remove_circle_rounded,
                                              size: 16,
                                              color: c.red,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              'Out of Stock',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: c.red,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  icon: Icon(
                                    Icons.more_vert_rounded,
                                    color: c.textPrimary,
                                  ),
                                  onSelected: (value) {
                                    if (value == 'edit') {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              AddProductScreen(product: p),
                                        ),
                                      );
                                    } else if (value == 'delete') {
                                      _deleteProduct(p);
                                    }
                                  },
                                  itemBuilder: (_) => const [
                                    PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit'),
                                    ),
                                    PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Quantity',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: c.textPrimary,
                                  ),
                                ),
                                Row(
                                  children: [
                                    QtyCircleButton(
                                      icon: Icons.remove_rounded,
                                      color: c.red,
                                      enabled: !isBusy && p.quantity > 0,
                                      onTap: () => _adjustQuantity(p, -1),
                                    ),
                                    const SizedBox(width: 10),
                                    Container(
                                      constraints: const BoxConstraints(
                                        minWidth: 46,
                                      ),
                                      height: 36,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.qtyChipBg,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      alignment: Alignment.center,
                                      child: isBusy
                                          ? SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: c.primary,
                                              ),
                                            )
                                          : Text(
                                              '${p.quantity}',
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                                color: c.textPrimary,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 10),
                                    QtyCircleButton(
                                      icon: Icons.add_rounded,
                                      color: c.green,
                                      enabled: !isBusy,
                                      onTap: () => _adjustQuantity(p, 1),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryChipPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChipPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? c.primary : c.surface,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: selected ? c.primary : c.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : c.textPrimary,
          ),
        ),
      ),
    );
  }
}
