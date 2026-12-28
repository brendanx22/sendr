import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/tokens.dart';

import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../shared/widgets/app_widgets.dart';
import 'notifications_service.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final notifier = ref.read(notificationsServiceProvider.notifier);
      await notifier.refresh();
      if (mounted && ref.read(notificationsServiceProvider).isNotEmpty) {
        notifier.markAllRead();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationsServiceProvider);
    return AppScaffold(
      title: 'Notifications',
      padding: EdgeInsets.zero,
      actions: [
        TextButton(
          onPressed: _markAllAsRead,
          child: const Text(
            'Mark all read',
            style: TextStyle(
              color: AppColors.authHeroLine,
              fontSize: AppFontSize.f13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
      body: notifications.isEmpty
          ? const _EmptyNotifications()
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xxl,
                AppSpace.sm,
                AppSpace.xxl,
                AppSpace.xxxl,
              ),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _NotificationTile(
                  notification: notification,
                  onTap: () => _handleNotificationTap(notification),
                );
              },
            ),
    );
  }

  void _markAllAsRead() {
    ref.read(notificationsServiceProvider.notifier).markAllRead();
  }

  void _handleNotificationTap(NotificationItem notification) {
    ref.read(notificationsServiceProvider.notifier).markRead(notification.id);

    if (notification.route != null) {
      context.push(notification.route!);
    }
  }
}

class _NotificationTile extends StatelessWidget {
  final NotificationItem notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: notification.isRead
          ? AppColors.surfaceSoft
          : AppColors.warmHighlight.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.xl),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: notification.isRead
                  ? AppColors.warmLineSoft
                  : AppColors.warmLine,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _NotificationIcon(type: notification.type),
              const SizedBox(width: AppSpace.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: AppFontSize.f16,
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w800,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: AppSpace.sm,
                            height: AppSpace.sm,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpace.six),
                    Text(
                      notification.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppFontSize.f14,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: AppSpace.md),
                    Text(
                      _formatTimestamp(notification.timestamp),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppFontSize.f12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return DateFormat('MMM d, y').format(timestamp);
    }
  }
}

class _NotificationIcon extends StatelessWidget {
  final NotificationType type;

  const _NotificationIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (type) {
      case NotificationType.transferSent:
        icon = Icons.north_east_rounded;
        color = AppColors.primary;
        break;
      case NotificationType.transferDelivered:
        icon = Icons.check_circle_rounded;
        color = AppColors.success;
        break;
      case NotificationType.transferFailed:
        icon = Icons.error_rounded;
        color = AppColors.error;
        break;
      case NotificationType.security:
        icon = Icons.security_rounded;
        color = AppColors.warning;
        break;
      case NotificationType.promo:
        icon = Icons.local_offer_rounded;
        color = AppColors.secondary;
        break;
    }

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}

class _EmptyNotifications extends StatelessWidget {
  const _EmptyNotifications();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.primary,
                size: 34,
              ),
            ),
            const SizedBox(height: AppSpace.eighteen),
            const Text(
              'No notifications yet',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: AppFontSize.f20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            const Text(
              'We\'ll notify you about important updates here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: AppFontSize.f14,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
