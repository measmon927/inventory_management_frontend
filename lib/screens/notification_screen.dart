import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/inventory_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/stockroom_widgets.dart';
import 'low_stock_screen.dart';
import 'out_of_stock_screen.dart';

class NotificationScreen extends ConsumerWidget {
  const NotificationScreen({super.key});

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hour(s) ago';
    return 'Yesterday';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.sm;
    final notifications = ref.watch(notificationsProvider);
    final notificationsEnabled = ref.watch(
      settingsProvider.select((s) => s.lowStockAlerts || s.outOfStockAlerts),
    );

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Clear activity notifications',
            onPressed: () {
              ref.read(activityNotificationsProvider.notifier).clearAll();
              showResultPopup(
                context,
                isSuccess: true,
                title: 'Notifications Cleared',
                message: 'All activity notifications have been cleared.',
              );
            },
            icon: Icon(Icons.delete_outline_rounded, color: c.textPrimary),
          ),
        ],
      ),
      body: !notificationsEnabled
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_off_outlined,
                      size: 48,
                      color: c.textSecondary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Notifications are turned off',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: c.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Enable notifications in Settings to receive low-stock and out-of-stock alerts.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                  ],
                ),
              ),
            )
          : notifications.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.notifications_none_rounded,
                        size: 52,
                        color: c.textSecondary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No notifications right now',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: c.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'You will be alerted when stock runs low or hits zero.',
                        style: TextStyle(fontSize: 13, color: c.textSecondary),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: notifications.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, index) {
                    final item = notifications[index];
                    final (icon, iconColor) = switch (item.kind) {
                      NotificationKind.lowStock => (
                          Icons.warning_amber_rounded,
                          c.primary,
                        ),
                      NotificationKind.outOfStock => (
                          Icons.remove_circle_rounded,
                          c.red,
                        ),
                      NotificationKind.stockUpdated => (
                          Icons.check_circle_rounded,
                          c.primary,
                        ),
                      NotificationKind.system => (
                          Icons.info_rounded,
                          c.primary,
                        ),
                    };

                    return ElevatedSurfaceCard(
                      borderRadius: 16,
                      padding: const EdgeInsets.all(16),
                      onTap: item.kind == NotificationKind.lowStock
                          ? () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const LowStockScreen(),
                                ),
                              )
                          : item.kind == NotificationKind.outOfStock
                              ? () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const OutOfStockScreen(),
                                    ),
                                  )
                              : null,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: c.qtyChipBg,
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
                                  item.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: c.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.message,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    color: c.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _formatTime(item.timestamp),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
