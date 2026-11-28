import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import 'transaction_details_screen.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final storage = Provider.of<StorageService>(context);
    final notifications = storage.notifications;
    final timeFormat = DateFormat('hh:mm a, dd MMM');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Notifications & Reminders'),
        elevation: 0,
        actions: [
          if (notifications.isNotEmpty) ...[
            TextButton(
              onPressed: () => storage.markAllNotificationsAsRead(),
              child: const Text('Mark all read'),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              tooltip: 'Clear all',
              onPressed: () => storage.clearAllNotifications(),
            ),
          ],
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none_rounded, size: 58, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  const Text(
                    'No notifications yet',
                    style: TextStyle(color: Colors.grey, fontSize: 15),
                  ),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: notifications.length,
              separatorBuilder: (ctx, i) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final notif = notifications[i];
                IconData icon;
                Color iconColor;

                switch (notif.type) {
                  case 'pending_reminder':
                    icon = Icons.hourglass_top_rounded;
                    iconColor = const Color(0xFFF9A825);
                    break;
                  case 'refund':
                    icon = Icons.currency_rupee_rounded;
                    iconColor = const Color(0xFFC2185B);
                    break;
                  case 'bill_due':
                    icon = Icons.calendar_month_rounded;
                    iconColor = const Color(0xFFE65100);
                    break;
                  default:
                    icon = Icons.notifications_rounded;
                    iconColor = AppColors.primaryBlue;
                }

                return ListTile(
                  tileColor: notif.isRead ? Colors.white : const Color(0xFFF0F7FF),
                  leading: Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: iconColor.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: iconColor, size: 22),
                      ),
                      if (!notif.isRead)
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: AppColors.primaryBlue,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Text(
                    notif.title,
                    style: TextStyle(
                      fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.bold,
                      fontSize: 14.5,
                      color: const Color(0xFF212121),
                    ),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 3),
                      Text(
                        notif.body,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        timeFormat.format(notif.createdAt),
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                  onTap: () {
                    storage.markNotificationAsRead(notif.id);
                    if (notif.transactionId != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => TransactionDetailsScreen(
                            transactionId: notif.transactionId!,
                          ),
                        ),
                      );
                    }
                  },
                );
              },
            ),
    );
  }
}
