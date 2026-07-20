import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../shared/theme/app_theme.dart';

enum ActivityType {
  login,
  logout,
  transferInitiated,
  settingsChanged,
  recipientAdded,
  fundingSourceAdded,
  securityAlert,
}

class ActivityLog {
  final String id;
  final ActivityType type;
  final String description;
  final DateTime timestamp;
  final String? ipAddress;
  final String? device;

  ActivityLog({
    required this.id,
    required this.type,
    required this.description,
    required this.timestamp,
    this.ipAddress,
    this.device,
  });
}

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  final List<ActivityLog> _activityLogs = [
    ActivityLog(
      id: '1',
      type: ActivityType.transferInitiated,
      description: 'Transfer of \$240.00 initiated to Aisha Bello',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      ipAddress: '192.168.1.100',
      device: 'iPhone 15 Pro',
    ),
    ActivityLog(
      id: '2',
      type: ActivityType.login,
      description: 'Successful login from new device',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      ipAddress: '192.168.1.100',
      device: 'iPhone 15 Pro',
    ),
    ActivityLog(
      id: '3',
      type: ActivityType.settingsChanged,
      description: 'Two-factor authentication enabled',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
      ipAddress: '192.168.1.105',
      device: 'MacBook Pro',
    ),
    ActivityLog(
      id: '4',
      type: ActivityType.recipientAdded,
      description: 'New recipient added: Aisha Bello',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
      ipAddress: '192.168.1.105',
      device: 'MacBook Pro',
    ),
    ActivityLog(
      id: '5',
      type: ActivityType.fundingSourceAdded,
      description: 'New card added: **** 9918',
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      ipAddress: '192.168.1.105',
      device: 'MacBook Pro',
    ),
    ActivityLog(
      id: '6',
      type: ActivityType.securityAlert,
      description: 'Password changed successfully',
      timestamp: DateTime.now().subtract(const Duration(days: 5)),
      ipAddress: '192.168.1.105',
      device: 'MacBook Pro',
    ),
    ActivityLog(
      id: '7',
      type: ActivityType.logout,
      description: 'Account logged out',
      timestamp: DateTime.now().subtract(const Duration(days: 7)),
      ipAddress: '192.168.1.105',
      device: 'MacBook Pro',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_rounded,
            color: AppTheme.textPrimary,
            size: 28,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Activity Log',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(
              Icons.filter_list_rounded,
              color: AppTheme.primaryColor,
            ),
            onPressed: () {
              _showFilterDialog(context);
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          itemCount: _activityLogs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final log = _activityLogs[index];
            return _ActivityLogTile(log: log);
          },
        ),
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Filter Activity',
          style: TextStyle(
            color: AppTheme.textPrimary,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FilterOption(
              label: 'All Activity',
              onTap: () => Navigator.pop(context),
            ),
            _FilterOption(
              label: 'Security Events',
              onTap: () => Navigator.pop(context),
            ),
            _FilterOption(
              label: 'Transfers',
              onTap: () => Navigator.pop(context),
            ),
            _FilterOption(
              label: 'Settings Changes',
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityLogTile extends StatelessWidget {
  final ActivityLog log;

  const _ActivityLogTile({required this.log});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ActivityIcon(type: log.type),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _formatTimestamp(log.timestamp),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (log.device != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    log.device!,
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (log.ipAddress != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'IP: ${log.ipAddress}',
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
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
      return DateFormat('MMM d, y • HH:mm').format(timestamp);
    }
  }
}

class _ActivityIcon extends StatelessWidget {
  final ActivityType type;

  const _ActivityIcon({required this.type});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (type) {
      case ActivityType.login:
        icon = Icons.login_rounded;
        color = AppTheme.successColor;
        break;
      case ActivityType.logout:
        icon = Icons.logout_rounded;
        color = AppTheme.textSecondary;
        break;
      case ActivityType.transferInitiated:
        icon = Icons.north_east_rounded;
        color = AppTheme.primaryColor;
        break;
      case ActivityType.settingsChanged:
        icon = Icons.settings_rounded;
        color = Colors.orange;
        break;
      case ActivityType.recipientAdded:
        icon = Icons.person_add_rounded;
        color = AppTheme.secondaryColor;
        break;
      case ActivityType.fundingSourceAdded:
        icon = Icons.account_balance_wallet_rounded;
        color = AppTheme.kTeal;
        break;
      case ActivityType.securityAlert:
        icon = Icons.security_rounded;
        color = AppTheme.errorColor;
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

class _FilterOption extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _FilterOption({
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.backgroundColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
