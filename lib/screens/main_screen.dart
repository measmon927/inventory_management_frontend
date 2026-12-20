import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/inventory_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'add_product_screen.dart';
import 'low_stock_screen.dart';
import 'notification_screen.dart';
import 'out_of_stock_screen.dart';
import 'product_list_screen.dart';
import 'profile_screen.dart';
import 'report_history_screen.dart';
import 'report_screen.dart';
import 'setting_screen.dart';

class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.sm;
    final user = ref.watch(authProvider.select((s) => s.user));
    final notifications = ref.watch(notificationsProvider);
    final summary = ref.watch(inventorySummaryProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.surface,
        elevation: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            tooltip: 'Menu',
            icon: Icon(Icons.menu_rounded, color: c.textPrimary, size: 28),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: Text(
          'INVENTORY',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.6,
            color: c.textPrimary,
          ),
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Notifications',
                icon: Icon(
                  Icons.notifications_none_rounded,
                  color: c.primary,
                  size: 26,
                ),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationScreen(),
                    ),
                  );
                },
              ),
              if (notifications.isNotEmpty)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: c.red,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.surface, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 6),
        ],
      ),
      drawer: Drawer(
        backgroundColor: c.surface,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(
                20,
                MediaQuery.of(context).padding.top + 24,
                20,
                24,
              ),
              color: c.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  UserAvatarCircle(
                    name: user?.name ?? 'User',
                    avatarPath: user?.avatarPath,
                    radius: 36,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user?.name ?? 'Workspace User',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.email ?? '',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  ListTile(
                    leading: Icon(Icons.person_rounded, color: c.textPrimary),
                    title: Text(
                      'Profile',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.warning_amber_rounded,
                      color: c.textPrimary,
                    ),
                    title: Text(
                      'Low Stock',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: summary.lowStockCount > 0
                        ? _DrawerCountBadge(
                            count: summary.lowStockCount,
                            bg: c.orangeSoft,
                            fg: c.orange,
                          )
                        : null,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const LowStockScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.remove_circle_outline_rounded,
                      color: c.textPrimary,
                    ),
                    title: Text(
                      'Out of Stock',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    trailing: summary.outOfStockCount > 0
                        ? _DrawerCountBadge(
                            count: summary.outOfStockCount,
                            bg: c.redSoft,
                            fg: c.red,
                          )
                        : null,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const OutOfStockScreen(),
                        ),
                      );
                    },
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.description_rounded,
                      color: c.textPrimary,
                    ),
                    title: Text(
                      'Reports History',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ReportHistoryScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: Icon(Icons.logout_rounded, color: c.red),
                    title: Text(
                      'Logout',
                      style: TextStyle(
                        color: c.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: () async {
                      Navigator.pop(context);
                      await ref.read(authProvider.notifier).logout();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        color: c.primary,
        onRefresh: () => Future.wait([
          ref.read(productsProvider.notifier).refresh(),
          ref.read(categoriesProvider.notifier).refresh(),
        ]),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          children: [
            _DashboardMenuCard(
              imagePath: 'assets/images/product_icon.png',
              title: 'Product',
              iconSize: 82,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProductListScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _DashboardMenuCard(
              imagePath: 'assets/images/add_stock.png',
              title: 'Add Stock',
              iconSize: 60,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddProductScreen()),
                );
              },
            ),
            const SizedBox(height: 16),
            _DashboardMenuCard(
              imagePath: 'assets/images/report.png',
              title: 'Report',
              iconSize: 62,
              onTap: () {
                Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const ReportScreen()));
              },
            ),
            const SizedBox(height: 16),
            _DashboardMenuCard(
              imagePath: 'assets/images/setting.png',
              title: 'Setting',
              iconSize: 62,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardMenuCard extends StatelessWidget {
  final String imagePath;
  final String title;
  final double iconSize;
  final VoidCallback onTap;

  const _DashboardMenuCard({
    required this.imagePath,
    required this.title,
    required this.iconSize,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.sm;

    return SizedBox(
      width: double.infinity,
      height: 160, // Same height for every container
      child: ElevatedSurfaceCard(
        borderRadius: 16,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              imagePath,
              width: iconSize,
              height: iconSize,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: c.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerCountBadge extends StatelessWidget {
  final int count;
  final Color bg;
  final Color fg;

  const _DrawerCountBadge({
    required this.count,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        '$count',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
