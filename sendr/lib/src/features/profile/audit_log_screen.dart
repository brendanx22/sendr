import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/ui/sendr_ui.dart';
import '../../shared/widgets/app_widgets.dart';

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

class AuditLogScreen extends ConsumerStatefulWidget {
  const AuditLogScreen({super.key});

  @override
  ConsumerState<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends ConsumerState<AuditLogScreen> {
  ActivityType? _filterType;
  bool _isLoading = false;
  late List<ActivityLog> _activityLogs = [
    ActivityLog(
      id: '1',
      type: ActivityType.transferInitiated,
      description: 'Simulated transfer of £240.00 initiated to Aisha Bello',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      ipAddress: '127.0.0.1',
      device: 'Local Sandbox',
    ),
    ActivityLog(
      id: '2',
      type: ActivityType.login,
      description: 'Successful login from local device',
      timestamp: DateTime.now().subtract(const Duration(hours: 5)),
      ipAddress: '127.0.0.1',
      device: 'Local Sandbox',
    ),
    ActivityLog(
      id: '3',
      type: ActivityType.settingsChanged,
      description: 'Two-factor authentication preferences updated',
      timestamp: DateTime.now().subtract(const Duration(days: 1)),
    ),
    ActivityLog(
      id: '4',
      type: ActivityType.recipientAdded,
      description: 'New Nigerian beneficiary added: Aisha Bello',
      timestamp: DateTime.now().subtract(const Duration(days: 2)),
    ),
    ActivityLog(
      id: '5',
      type: ActivityType.fundingSourceAdded,
      description: 'Simulated UK debit card added: •••• 9918',
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (ref.read(useBackendApiProvider)) {
      _activityLogs = const [];
      _isLoading = true;
    }
    Future.microtask(_loadSecurityAuditLogs);
  }

  String _describeAction(String action) {
    final upper = action.toUpperCase();
    return switch (upper) {
      'USER_REGISTERED' => 'Account created',
      'USER_LOGIN' => 'Signed in with password',
      'USER_LOGIN_PIN' => 'Signed in with 6-digit PIN',
      'USER_LOGIN_FAILED' ||
      'USER_LOGIN_PIN_FAILED' => 'Failed sign-in attempt',
      'USER_LOGIN_LOCKED' ||
      'USER_LOGIN_PIN_LOCKED' => 'Sign-in temporarily locked',
      'PIN_CONFIGURED' => '6-digit transfer PIN saved',
      'PIN_LOCKED' || 'PIN_VERIFY_FAILED' => 'PIN verification alert',
      'PROFILE_UPDATED' => 'Profile details updated',
      'SESSION_REVOKED' => 'Active session revoked',
      _ =>
        upper
            .split('_')
            .where((s) => s.isNotEmpty)
            .map((s) => '${s[0]}${s.substring(1).toLowerCase()}')
            .join(' '),
    };
  }

  ActivityType _mapAction(String action) {
    final upper = action.toUpperCase();
    if (upper.contains('LOGIN_FAILED') || upper.contains('LOCKED')) {
      return ActivityType.securityAlert;
    }
    if (upper.contains('LOGIN')) return ActivityType.login;
    if (upper.contains('LOGOUT') || upper.contains('SESSION')) {
      return ActivityType.logout;
    }
    if (upper.contains('TRANSFER') || upper.contains('RECURRING')) {
      return ActivityType.transferInitiated;
    }
    if (upper.contains('BENEFICIARY')) return ActivityType.recipientAdded;
    if (upper.contains('FUNDING') || upper.contains('WALLET')) {
      return ActivityType.fundingSourceAdded;
    }
    if (upper.contains('PIN') ||
        upper.contains('PASSWORD') ||
        upper.contains('LOCK')) {
      return ActivityType.securityAlert;
    }
    return ActivityType.settingsChanged;
  }

  Future<void> _loadSecurityAuditLogs() async {
    if (!ref.read(useBackendApiProvider)) return;
    if (mounted && !_isLoading) setState(() => _isLoading = true);
    final api = ref.read(apiClientProvider);
    final token = await api.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    try {
      final data = await api.get('/me/security') as Map<String, dynamic>;
      final events =
          (data['recentSecurityEvents'] ?? data['recentAuditEvents'])
              as List<dynamic>? ??
          const [];
      if (mounted) {
        setState(() {
          _activityLogs = [
            for (final raw in events.whereType<Map<String, dynamic>>())
              ActivityLog(
                id: raw['id'] as String? ?? '',
                type: _mapAction(raw['action'] as String? ?? ''),
                description: _describeAction(
                  raw['action'] as String? ?? 'EVENT',
                ),
                timestamp:
                    DateTime.tryParse(raw['createdAt'] as String? ?? '') ??
                    DateTime.now(),
                ipAddress: raw['ipAddress'] as String?,
              ),
          ];
        });
      }
    } catch (_) {
      // Keep current list on transient network error.
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibleLogs = _filterType == null
        ? _activityLogs
        : _activityLogs.where((e) => e.type == _filterType).toList();

    return AppScaffold(
      title: 'Activity Log',
      padding: EdgeInsets.zero,
      actions: [
        SendrHeroIconButton(
          icon: Icons.filter_list_rounded,
          tooltip: 'Filter',
          onTap: () {
            _showFilterDialog(context);
          },
        ),
      ],
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : visibleLogs.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.xxl),
                child: Text(
                  'No account activity recorded yet.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xxl,
                AppSpace.sm,
                AppSpace.xxl,
                AppSpace.xxxl,
              ),
              itemCount: visibleLogs.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
              itemBuilder: (context, index) {
                final log = visibleLogs[index];
                return _ActivityLogTile(log: log);
              },
            ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Filter Activity'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _FilterOption(
              label: 'All Activity',
              onTap: () {
                setState(() => _filterType = null);
                Navigator.pop(dialogContext);
              },
            ),
            const SizedBox(height: AppSpace.sm),
            _FilterOption(
              label: 'Security Events',
              onTap: () {
                setState(() => _filterType = ActivityType.securityAlert);
                Navigator.pop(dialogContext);
              },
            ),
            const SizedBox(height: AppSpace.sm),
            _FilterOption(
              label: 'Transfers',
              onTap: () {
                setState(() => _filterType = ActivityType.transferInitiated);
                Navigator.pop(dialogContext);
              },
            ),
            const SizedBox(height: AppSpace.sm),
            _FilterOption(
              label: 'Settings Changes',
              onTap: () {
                setState(() => _filterType = ActivityType.settingsChanged);
                Navigator.pop(dialogContext);
              },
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
      padding: const EdgeInsets.all(AppSpace.xl),
      decoration: BoxDecoration(
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.warmLineSoft),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ActivityIcon(type: log.type),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.description,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(
                  _formatTimestamp(log.timestamp),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: AppFontSize.f12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (log.device != null) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    log.device!,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                if (log.ipAddress != null) ...[
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    'IP: ${log.ipAddress}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f11,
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
        color = AppColors.success;
        break;
      case ActivityType.logout:
        icon = Icons.logout_rounded;
        color = AppColors.textSecondary;
        break;
      case ActivityType.transferInitiated:
        icon = Icons.north_east_rounded;
        color = AppColors.primary;
        break;
      case ActivityType.settingsChanged:
        icon = Icons.settings_rounded;
        color = AppColors.warning;
        break;
      case ActivityType.recipientAdded:
        icon = Icons.person_add_rounded;
        color = AppColors.secondary;
        break;
      case ActivityType.fundingSourceAdded:
        icon = Icons.account_balance_wallet_rounded;
        color = AppColors.primary;
        break;
      case ActivityType.securityAlert:
        icon = Icons.security_rounded;
        color = AppColors.error;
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

  const _FilterOption({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSoft,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.warmLineSoft),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: AppFontSize.f15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMutedLight,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
