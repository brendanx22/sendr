import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../auth/auth_service.dart';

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
    if (ref.watch(useBackendApiProvider)) {
      final isAuthenticated = ref.watch(
        authServiceProvider.select((a) => a.isAuthenticated),
      );
      if (isAuthenticated) {
        Future.microtask(refresh);
      }
      return const [];
    }

    final now = DateTime.now();

    return [
      NotificationItem(
        id: '1',
        title: 'Transfer Delivered',
        message:
            'Your transfer of £240.00 to Aisha Bello has been delivered successfully.',
        type: NotificationType.transferDelivered,
        timestamp: now.subtract(const Duration(hours: 2)),
        isRead: false,
        route: '/history',
      ),
      NotificationItem(
        id: '2',
        title: 'Transfer Sent',
        message: 'You sent £85.50 to Aisha Bello.',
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
        title: 'Test Mode Active',
        message:
            'SendR is running in pre-launch simulation mode. No real funds are moved.',
        type: NotificationType.promo,
        timestamp: now.subtract(const Duration(days: 3)),
        isRead: true,
      ),
    ];
  }

  NotificationType _mapType(String? raw) {
    return switch (raw?.toUpperCase()) {
      'TRANSFER_PAID' => NotificationType.transferDelivered,
      'TRANSFER_FAILED' ||
      'TRANSFER_REFUNDED' => NotificationType.transferFailed,
      'SECURITY' => NotificationType.security,
      _ => NotificationType.transferSent,
    };
  }

  Future<void> refresh() async {
    if (!ref.read(useBackendApiProvider)) return;
    try {
      final list =
          await ref.read(apiClientProvider).get('/notifications')
              as List<dynamic>;
      state = [
        for (final raw in list)
          NotificationItem(
            id: (raw as Map<String, dynamic>)['id'] as String,
            title: raw['title'] as String,
            message: raw['message'] as String,
            type: _mapType(raw['type'] as String?),
            timestamp: DateTime.parse(raw['createdAt'] as String),
            isRead: raw['isRead'] == true,
            route: '/history',
          ),
      ];
    } catch (_) {}
  }

  void markAllRead() {
    state = [
      for (final notification in state) notification.copyWith(isRead: true),
    ];
    if (ref.read(useBackendApiProvider)) {
      ref
          .read(apiClientProvider)
          .post('/notifications/read-all', data: {})
          .catchError((_) => null);
    }
  }

  void markRead(String id) {
    state = [
      for (final notification in state)
        if (notification.id == id)
          notification.copyWith(isRead: true)
        else
          notification,
    ];
    if (ref.read(useBackendApiProvider)) {
      ref
          .read(apiClientProvider)
          .patch('/notifications/$id/read', data: {})
          .catchError((_) => null);
    }
  }
}

final notificationsServiceProvider =
    NotifierProvider<NotificationsService, List<NotificationItem>>(
      NotificationsService.new,
    );
