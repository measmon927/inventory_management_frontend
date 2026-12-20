import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/inventory_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'low_stock_screen.dart';
import 'product_detail_screen.dart';

class OutOfStockScreen extends ConsumerWidget {
  const OutOfStockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.sm;
    final outAsync = ref.watch(outOfStockProductsProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Out of Stock'),
      ),
      body: RefreshIndicator(
        color: c.primary,
        onRefresh: () => ref.read(productsProvider.notifier).refresh(),
        child: outAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: c.primary),
          ),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.read(productsProvider.notifier).refresh(),
          ),
          data: (items) {
            if (items.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 110),
                  Center(
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 52,
                          color: c.green,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No out-of-stock products',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: c.textPrimary,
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
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (_, index) => StockAlertProductCard(
                product: items[index],
                accentColor: c.red,
                softBgColor: c.redSoft,
                statusText: 'Out of Stock',
                icon: Icons.remove_circle_rounded,
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(
                        productId: items[index].id,
                        initialProduct: items[index],
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
