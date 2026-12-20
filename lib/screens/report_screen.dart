import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../core/theme/app_theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/inventory_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'product_detail_screen.dart';

class ReportScreen extends ConsumerWidget {
  const ReportScreen({super.key});

  Future<void> _exportPdf(
    BuildContext context,
    WidgetRef ref,
    List<Product> products,
    List<Category> categories,
    InventorySummary summary,
  ) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            'STOCK REPORT',
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Generated: ${DateTime.now().toLocal()}'),
          pw.SizedBox(height: 18),
          pw.Row(
            children: [
              _pdfSummary('Total Products', '${summary.totalItems}'),
              _pdfSummary('Total Quantity', '${summary.totalUnits}'),
              _pdfSummary('Low Stock', '${summary.lowStockCount}'),
              _pdfSummary('Out of Stock', '${summary.outOfStockCount}'),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Text(
            'Total Stock Value: \$${summary.totalValue.toStringAsFixed(2)}',
            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'ALL PRODUCTS',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: const ['Product', 'Qty', 'Price', 'Stock Value'],
            data: products
                .map((p) => [
                      p.name,
                      '${p.quantity}',
                      '\$${p.price.toStringAsFixed(2)}',
                      '\$${(p.quantity * p.price).toStringAsFixed(2)}',
                    ])
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF51129B),
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
          pw.SizedBox(height: 20),
          pw.Text(
            'CATEGORIES',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: const ['Category', 'Description'],
            data: categories
                .map((c) => [c.name, c.description ?? ''])
                .toList(),
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF51129B),
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
          ),
        ],
      ),
    );

    try {
      await ref.read(reportHistoryProvider.notifier).addReport(
            title: 'Full Inventory Report',
            totalProducts: summary.totalItems,
            totalQuantity: summary.totalUnits,
            totalValue: summary.totalValue,
          );

      await Printing.layoutPdf(onLayout: (_) async => doc.save());

      if (context.mounted) {
        await showResultPopup(
          context,
          isSuccess: true,
          title: 'Report Exported',
          message: 'Your stock report has been saved to Reports History.',
        );
      }
    } catch (e) {
      if (context.mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: 'Export Failed',
          message: e.toString(),
        );
      }
    }
  }

  pw.Widget _pdfSummary(String label, String value) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(8),
        margin: const pw.EdgeInsets.only(right: 5),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey400),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 4),
            pw.Text(
              value,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.sm;
    final productsAsync = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final summary = ref.watch(inventorySummaryProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Stock Report'),
        actions: [
          IconButton(
            tooltip: 'Export PDF Report',
            onPressed: productsAsync.hasValue
                ? () => _exportPdf(
                      context,
                      ref,
                      productsAsync.value!,
                      categories,
                      summary,
                    )
                : null,
            icon: Icon(Icons.ios_share_rounded, color: c.primary),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: c.primary,
        onRefresh: () => Future.wait([
          ref.read(productsProvider.notifier).refresh(),
          ref.read(categoriesProvider.notifier).refresh(),
        ]),
        child: productsAsync.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: c.primary),
          ),
          error: (err, _) => ErrorStateView(
            message: err.toString(),
            onRetry: () => ref.read(productsProvider.notifier).refresh(),
          ),
          data: (products) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Text(
                'Stock Overview',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _OverviewTileCard(
                icon: Icons.inventory_2_rounded,
                iconBg: c.blueSoft,
                iconColor: c.blue,
                label: 'Total Products',
                value: '${summary.totalItems}',
              ),
              const SizedBox(height: 12),
              _OverviewTileCard(
                icon: Icons.shopping_cart_outlined,
                iconBg: c.orangeSoft,
                iconColor: c.orange,
                label: 'Total Quantity',
                value: '${summary.totalUnits}',
              ),
              const SizedBox(height: 12),
              _OverviewTileCard(
                icon: Icons.attach_money_rounded,
                iconBg: c.greenSoft,
                iconColor: c.green,
                label: 'Total Stock Value',
                value: '\$${summary.totalValue.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 20),
              Text(
                'Stock Status',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatusSummaryTile(
                      count: summary.inStockCount,
                      label: 'In Stock',
                      bg: c.greenSoft,
                      fg: c.green,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatusSummaryTile(
                      count: summary.lowStockCount,
                      label: 'Low Stock',
                      bg: c.orangeSoft,
                      fg: c.orange,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatusSummaryTile(
                      count: summary.outOfStockCount,
                      label: 'Out',
                      bg: c.redSoft,
                      fg: c.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text(
                'All Products',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              if (products.isEmpty)
                ElevatedSurfaceCard(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No products in inventory yet.',
                      style: TextStyle(color: c.textSecondary),
                    ),
                  ),
                )
              else
                for (final p in products) ...[
                  ElevatedSurfaceCard(
                    borderRadius: 16,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: c.blueSoft,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.inventory_2_rounded,
                            color: c.blue,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                p.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: c.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'Qty: ${p.quantity} | Price: \$${p.price.toStringAsFixed(1)}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '\$${(p.quantity * p.price).toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.green,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ),
    );
  }
}

class _OverviewTileCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String label;
  final String value;

  const _OverviewTileCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return ElevatedSurfaceCard(
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusSummaryTile extends StatelessWidget {
  final int count;
  final String label;
  final Color bg;
  final Color fg;

  const _StatusSummaryTile({
    required this.count,
    required this.label,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: c.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
