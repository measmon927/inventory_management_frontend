import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/core_providers.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/stockroom_widgets.dart';

class SettingScreen extends ConsumerStatefulWidget {
  const SettingScreen({super.key});

  @override
  ConsumerState<SettingScreen> createState() => _SettingScreenState();
}

class _SettingScreenState extends ConsumerState<SettingScreen> {
  bool _clearing = false;

  Future<void> _clearAllProducts() async {
    final confirmed = await showStockConfirmDialog(
      context: context,
      title: 'Clear All Products?',
      message: 'This will permanently delete every product from the database. This cannot be undone.',
      confirmLabel: 'Clear All',
    );
    if (!confirmed || !mounted) return;

    setState(() => _clearing = true);
    try {
      await ref.read(productsProvider.notifier).deleteAllProducts();
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: true,
          title: 'Inventory Cleared',
          message: 'All products have been deleted from the database.',
        );
      }
    } catch (e) {
      if (mounted) {
        await showResultPopup(
          context,
          isSuccess: false,
          title: 'Clear Failed',
          message: e.toString(),
        );
      }
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  void _showAboutDialog(String apiUrl) {
    final c = context.sm;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Stock Management App',
          style: TextStyle(fontWeight: FontWeight.w700, color: c.textPrimary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manage inventory, track low & out-of-stock alerts, and export stock reports.',
              style: TextStyle(color: c.textSecondary, fontSize: 13.5),
            ),
            const SizedBox(height: 12),
            Text(
              'API Server: $apiUrl',
              style: TextStyle(
                color: c.primary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              showServerConfigSheet(
                context,
                currentUrl: apiUrl,
                onSave: (url) async {
                  await ref.read(settingsProvider.notifier).setApiBaseUrl(url);
                  ref.invalidate(productsProvider);
                  ref.invalidate(categoriesProvider);
                },
                onTest: () => ref.read(apiServiceProvider).testConnection(),
              );
            },
            child: const Text('Configure API'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            style: FilledButton.styleFrom(backgroundColor: c.primary),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    final settings = ref.watch(settingsProvider);
    final notificationsOn =
        settings.lowStockAlerts || settings.outOfStockAlerts;
    final isDark =
        settings.themeMode == ThemeMode.dark ||
        (settings.themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Center(
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: c.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.settings_rounded,
                color: Colors.white,
                size: 42,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text(
              'Stock Management App',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: c.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Notifications toggle
          _SettingTileCard(
            icon: Icons.notifications_active_rounded,
            title: 'Notifications',
            subtitle: 'Enable or disable notifications',
            trailing: Switch(
              value: notificationsOn,
              inactiveThumbColor: Colors.deepPurple,
              activeThumbColor: Colors.white,
              activeTrackColor: c.primary.withValues(alpha: 0.7),
              onChanged: (val) async {
                await ref
                    .read(settingsProvider.notifier)
                    .setLowStockAlerts(val);
                await ref
                    .read(settingsProvider.notifier)
                    .setOutOfStockAlerts(val);
              },
            ),
          ),
          const SizedBox(height: 12),

          // Dark Mode toggle
          _SettingTileCard(
            icon: Icons.dark_mode_rounded,
            title: 'Dark Mode',
            subtitle: 'Enable dark theme',
            trailing: Switch(
              value: isDark,
              inactiveThumbColor: Colors.deepPurple,
              activeThumbColor: Colors.white,
              activeTrackColor: c.primary.withValues(alpha: 0.7),
              onChanged: (val) {
                ref
                    .read(settingsProvider.notifier)
                    .setThemeMode(val ? ThemeMode.dark : ThemeMode.light);
              },
            ),
          ),
          const SizedBox(height: 12),

          // Clear All Products
          _SettingTileCard(
            icon: Icons.delete_rounded,
            title: 'Clear All Products',
            subtitle: 'Delete all products from database',
            trailing: _clearing
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.primary,
                    ),
                  )
                : null,
            onTap: _clearing ? null : _clearAllProducts,
          ),
          const SizedBox(height: 12),

          // About
          _SettingTileCard(
            icon: Icons.info_outline_rounded,
            title: 'About',
            subtitle: 'Application information',
            onTap: () => _showAboutDialog(settings.apiBaseUrl),
          ),
          const SizedBox(height: 12),

          // Version
          const _SettingTileCard(
            icon: Icons.code_rounded,
            title: 'Version',
            subtitle: 'v1.0.0',
          ),
          const SizedBox(height: 12),

          // Log Out
          _SettingTileCard(
            icon: Icons.logout_rounded,
            title: 'Log Out',
            subtitle: 'Log Out of the account!',
            onTap: () async {
              await ref.read(authProvider.notifier).logout();
              if (context.mounted) {
                Navigator.of(context).popUntil((route) => route.isFirst);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _SettingTileCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _SettingTileCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;
    return ElevatedSurfaceCard(
      borderRadius: 16,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: c.primary, size: 22),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12.5, color: c.textSecondary),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
