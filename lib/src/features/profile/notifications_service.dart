import 'package:flutter_riverpod/flutter_riverpod.dart';

enum NotificationType {
  transferSent,
  transferDelivered,
  transferFailed,
  security,
  promo,
}

class NotificationItem {
  final String id;
  final String title;
  final String message;
  final NotificationType type;
  final DateTime timestamp;
  final bool isRead;
  final String? route;

  const NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.type,
    required this.timestamp,
    this.isRead = false,
    this.route,
  });

  NotificationItem copyWith({bool? isRead, DateTime? timestamp}) =>
      NotificationItem(
        id: id,
        title: title,
        message: message,
        type: type,
        timestamp: timestamp ?? this.timestamp,
        isRead: isRead ?? this.isRead,
        route: route,
      );
}

class NotificationsService extends Notifier<List<NotificationItem>> {
  @override
  List<NotificationItem> build() {
    final now = DateTime.now();

    return [
      NotificationItem(
        id: '1',
        title: 'Transfer Delivered',
        message:
            'Your transfer of \$240.00 to Aisha Bello has been delivered successfully.',
        type: NotificationType.transferDelivered,
        timestamp: now.subtract(const Duration(hours: 2)),
        isRead: false,
        route: '/history',
      ),
      NotificationItem(
        id: '2',
        title: 'Transfer Sent',
        message: 'You sent \$85.50 to Mobile top-up.',
        type: NotificationType.transferSent,
        timestamp: now.subtract(const Duration(days: 1)),
        isRead: true,
      ),
      NotificationItem(
        id: '3',
        title: 'Security Alert',
        message: 'New login detected from a new device. Was this you?',
        type: NotificationType.security,
        timestamp: now.subtract(const Duration(days: 2)),
        isRead: false,
      ),
      NotificationItem(
        id: '4',
        title: 'Special Offer',
        message:
            'Send \$500 or more this week and get zero fees on your next transfer!',
        type: NotificationType.promo,
        timestamp: now.subtract(const Duration(days: 3)),
        isRead: true,
      ),
    ];
  }

  void markAllRead() {
    state = [for (final notification in state) notification.copyWith(isRead: true)];
  }

  void markRead(String id) {
    state = [
      for (final notification in state)
        if (notification.id == id)
          notification.copyWith(isRead: true)
        else
          notification,
    ];
  }
}

final notificationsServiceProvider =
    NotifierProvider<NotificationsService, List<NotificationItem>>(
      NotificationsService.new,
    );
