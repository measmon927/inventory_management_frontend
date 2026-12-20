import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../main.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/core_providers.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'add_product_screen.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final int productId;
  final Product? initialProduct;

  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  bool _adjusting = false;
  bool _deleting = false;

  Future<void> _adjustQuantity(Product product, int delta) async {
    if (_adjusting || _deleting) return;
    if (product.quantity + delta < 0) return;

    setState(() => _adjusting = true);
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
      if (mounted) setState(() => _adjusting = false);
    }
  }

  Future<void> _deleteProduct(Product product) async {
    if (_deleting) return;
    final confirmed = await showStockConfirmDialog(
      context: context,
      title: 'Delete Product?',
      message:
          'Remove "${product.name}" from your inventory? This cannot be undone.',
      confirmLabel: 'Delete',
    );
    if (!confirmed || !mounted) return;

    setState(() => _deleting = true);
    try {
      await ref.read(productsProvider.notifier).deleteProduct(product.id);
      if (mounted) {
        Navigator.of(context).pop();
      }
      final rootCtx = rootNavigatorKey.currentContext;
      if (rootCtx != null && rootCtx.mounted) {
        await showResultPopup(
          rootCtx,
          isSuccess: true,
          title: 'Product Deleted',
          message: '"${product.name}" has been removed from inventory.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _deleting = false);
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
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    final threshold = ref.watch(
      settingsProvider.select((s) => s.lowStockThreshold),
    );
    final api = ref.watch(apiServiceProvider);

    final product =
        products.where((p) => p.id == widget.productId).firstOrNull ??
        widget.initialProduct;

    if (product == null) {
      return Scaffold(
        backgroundColor: c.background,
        appBar: AppBar(
          backgroundColor: c.background,
          title: const Text('Product Details'),
        ),
        body: Center(
          child: Text(
            'Product not found.',
            style: TextStyle(fontSize: 15, color: c.textSecondary),
          ),
        ),
      );
    }

    final categoryName = product.categoryId != null
        ? categories
              .where((cat) => cat.id == product.categoryId)
              .map((cat) => cat.name)
              .firstOrNull
        : null;

    final status = product.status(lowStockThreshold: threshold);
    final (statusLabel, statusBg, statusFg, statusIcon) = switch (status) {
      StockStatus.inStock => (
        'In Stock',
        c.greenSoft,
        c.green,
        Icons.check_circle_rounded,
      ),
      StockStatus.lowStock => (
        'Low Stock',
        c.orangeSoft,
        c.orange,
        Icons.warning_amber_rounded,
      ),
      StockStatus.outOfStock => (
        'Out of Stock',
        c.redSoft,
        c.red,
        Icons.remove_circle_rounded,
      ),
    };

    final imageUrl = api.imageUrl(product.imagePath);
    final totalValue = product.quantity * product.price;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Product Details'),
      ),
      body: RefreshIndicator(
        color: c.primary,
        onRefresh: () => Future.wait([
          ref.read(productsProvider.notifier).refresh(),
          ref.read(categoriesProvider.notifier).refresh(),
        ]),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Product Hero Image Card
            ElevatedSurfaceCard(
              borderRadius: 18,
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (imageUrl.isNotEmpty)
                      Image.network(
                        imageUrl,
                        headers: api.imageAuthHeaders,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const _DetailImagePlaceholder(),
                      )
                    else
                      const _DetailImagePlaceholder(),
                    Positioned(
                      top: 12,
                      right: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 15, color: statusFg),
                            const SizedBox(width: 5),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: statusFg,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Product Summary Card (Name, Code, Category, Price & Stock Value)
            ElevatedSurfaceCard(
              borderRadius: 16,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: c.primaryLight,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          product.displayCode,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (categoryName != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: c.blueSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.category_rounded,
                                size: 13,
                                color: c.blue,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                categoryName,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: c.blue,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _PriceMetricBox(
                          label: 'Unit Price',
                          value: '\$${product.price.toStringAsFixed(2)}',
                          valueColor: c.green,
                          bgColor: c.greenSoft,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PriceMetricBox(
                          label: 'Total Value',
                          value: '\$${totalValue.toStringAsFixed(2)}',
                          valueColor: c.primary,
                          bgColor: c.primaryLight,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Stock Quantity Adjustment Card
            ElevatedSurfaceCard(
              borderRadius: 16,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Stock Quantity',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Tap + or − to adjust stock',
                        style: TextStyle(fontSize: 12, color: c.textSecondary),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      QtyCircleButton(
                        icon: Icons.remove_rounded,
                        color: c.red,
                        size: 32,
                        enabled: !_adjusting && product.quantity > 0,
                        onTap: () => _adjustQuantity(product, -1),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        constraints: const BoxConstraints(minWidth: 52),
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: c.qtyChipBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: _adjusting
                            ? SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: c.primary,
                                ),
                              )
                            : Text(
                                '${product.quantity}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: c.textPrimary,
                                ),
                              ),
                      ),
                      const SizedBox(width: 12),
                      QtyCircleButton(
                        icon: Icons.add_rounded,
                        color: c.green,
                        size: 32,
                        enabled: !_adjusting,
                        onTap: () => _adjustQuantity(product, 1),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Product Information & Description Card
            ElevatedSurfaceCard(
              borderRadius: 16,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Product Information',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _InfoRow(
                    icon: Icons.category_outlined,
                    label: 'Category',
                    value: categoryName ?? 'Uncategorized',
                  ),
                  Divider(height: 20, color: c.border),
                  _InfoRow(
                    icon: Icons.qr_code_2_rounded,
                    label: 'Product Code',
                    value: product.displayCode,
                  ),
                  Divider(height: 20, color: c.border),
                  _InfoRow(
                    icon: Icons.info_outline_rounded,
                    label: 'Stock Status',
                    value: statusLabel,
                    valueColor: statusFg,
                  ),
                  Divider(height: 20, color: c.border),
                  Text(
                    'Description',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    product.description != null &&
                            product.description!.trim().isNotEmpty
                        ? product.description!.trim()
                        : 'No description provided.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color:
                          product.description != null &&
                              product.description!.trim().isNotEmpty
                          ? c.textPrimary
                          : c.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Primary Edit & Delete Actions
            AppPrimaryButton(
              label: 'Edit Product',
              leadingIcon: Icons.edit_rounded,
              borderRadius: 16,
              height: 52,
              onPressed: _deleting
                  ? null
                  : () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddProductScreen(product: product),
                        ),
                      );
                    },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _deleting ? null : () => _deleteProduct(product),
                style: OutlinedButton.styleFrom(
                  backgroundColor: c.redSoft,
                  foregroundColor: c.red,
                  side: BorderSide(color: c.red.withValues(alpha: 0.25)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                label: const Text(
                  'Delete Product',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailImagePlaceholder extends StatelessWidget {
  const _DetailImagePlaceholder();

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Container(
      color: c.primaryLight,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inventory_2_outlined, size: 58, color: c.primary),
          const SizedBox(height: 8),
          Text(
            'No product image',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: c.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PriceMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color bgColor;

  const _PriceMetricBox({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Row(
      children: [
        Icon(icon, size: 18, color: c.textSecondary),
        const SizedBox(width: 10),
        Text(label, style: TextStyle(fontSize: 13.5, color: c.textSecondary)),
        const Spacer(),
        Flexible(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? c.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
