import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/app_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../auth/auth_service.dart';

class DemoProfile {
  final String name;
  final String email;
  final String phone;

  const DemoProfile({
    required this.name,
    required this.email,
    required this.phone,
  });

  DemoProfile copyWith({String? name, String? email, String? phone}) =>
      DemoProfile(
        name: name ?? this.name,
        email: email ?? this.email,
        phone: phone ?? this.phone,
      );
}

final demoProfileProvider = StateProvider<DemoProfile>(
  (ref) => const DemoProfile(
    name: 'Nwanne Okafor',
    email: 'nwanne@sendr.app',
    phone: '+1 302 555 0199',
  ),
);

final demoLanguageProvider = StateProvider<String>((ref) => 'English');
final demoCurrencyProvider = StateProvider<String>((ref) => 'USD');
final notificationPreferencesProvider = StateProvider<Map<String, bool>>(
  (ref) => {
    'Transfers and receipts': true,
    'Security alerts': true,
    'Exchange rate updates': false,
    'Offers and rewards': false,
  },
);

const _prefLangKey = 'sendr.pref.language.v1';
const _prefCurrencyKey = 'sendr.pref.currency.v1';
const _prefNotifsKey = 'sendr.pref.notifications.v1';

class IntroCarouselScreen extends StatefulWidget {
  const IntroCarouselScreen({super.key});

  @override
  State<IntroCarouselScreen> createState() => _IntroCarouselScreenState();
}

class _IntroCarouselScreenState extends State<IntroCarouselScreen> {
  final _controller = PageController();
  int _page = 0;
  static const _slides = [
    (
      'Send money home',
      'Fast, clear transfers to the people and places that matter.',
      Icons.send_rounded,
    ),
    (
      'Know the rate upfront',
      'See the exchange rate, fee, and recipient amount before you pay.',
      Icons.currency_exchange_rounded,
    ),
    (
      'Track every transfer',
      'Follow your money from payment through payout with clear updates.',
      Icons.track_changes_rounded,
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: 'How SendR works',
    padding: EdgeInsets.zero,
    body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (value) => setState(() => _page = value),
              itemBuilder: (context, index) {
                final slide = _slides[index];
                return Padding(
                  padding: const EdgeInsets.all(AppSpace.xxxl),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: .08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          slide.$3,
                          size: 52,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xxxl),
                      Text(
                        slide.$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: AppFontSize.f28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      Text(
                        slide.$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: AppFontSize.f16,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _slides.length,
              (index) => AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
                width: index == _page ? 22 : 8,
                height: AppSpace.sm,
                decoration: BoxDecoration(
                  color: index == _page
                      ? AppColors.primary
                      : AppColors.warmLine,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpace.xxl),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  if (_page < _slides.length - 1) {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  } else {
                    context.go('/signup');
                  }
                },
                child: Text(
                  _page == _slides.length - 1 ? 'Get started' : 'Continue',
                ),
              ),
            ),
          ),
        ],
      ),
  );
}

class AccountCreatedScreen extends ConsumerWidget {
  const AccountCreatedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstName = ref.watch(authServiceProvider).fullName?.split(' ').first;
    return AppScaffold(
      showAppBar: false,
      padding: EdgeInsets.zero,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.twentyeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.success,
                  size: 56,
                ),
              ),
              const SizedBox(height: AppSpace.xxl),
              Text(
                firstName != null && firstName.isNotEmpty
                    ? 'Welcome, $firstName!'
                    : 'Your account is ready',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: AppFontSize.f28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: AppSpace.ten),
              const Text(
                'Your identity has been verified. You can now explore SendR and prepare your first transfer.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpace.xxl),
              AppCard(
                child: Column(
                  children: [
                    _NextStepTile(
                      icon: Icons.person_add_alt_rounded,
                      title: 'Add a recipient',
                      subtitle: 'Save who you send to most',
                      onTap: () => context.go('/add-recipient'),
                    ),
                    const Divider(height: AppSpace.xxl),
                    _NextStepTile(
                      icon: Icons.account_balance_wallet_rounded,
                      title: 'Fund your wallet',
                      subtitle: 'Add a bank account or card',
                      onTap: () => context.go('/funding'),
                    ),
                    const Divider(height: AppSpace.xxl),
                    _NextStepTile(
                      icon: Icons.send_rounded,
                      title: 'Send your first transfer',
                      subtitle: 'See rates and fees upfront',
                      onTap: () => context.go('/send'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpace.xxl),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'Get started',
                  height: 56,
                  onPressed: () => context.go('/'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NextStepTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NextStepTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: AppSpace.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: AppFontSize.f15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: AppFontSize.f13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authServiceProvider);
    _name = TextEditingController(text: auth.fullName ?? '');
    _email = TextEditingController(text: auth.email ?? '');
    _phone = TextEditingController(text: auth.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final usingBackend = ref.read(useBackendApiProvider);
    if (_name.text.trim().isEmpty ||
        (!usingBackend && !_email.text.contains('@')) ||
        _phone.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a name, valid email, and phone number.'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider.notifier).updateProfile(
            fullName: _name.text.trim(),
            email: usingBackend ? null : _email.text.trim(),
            phone: _phone.text.trim(),
          );
      if (!mounted) return;
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update profile: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final usingBackend = ref.watch(useBackendApiProvider);
    return AppScaffold(
      title: 'Personal details',
      padding: EdgeInsets.zero,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.xxl),
        children: [
          const Text(
            'Edit your details',
            style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpace.xxl),
          _ProfileField(controller: _name, label: 'Full name'),
          const SizedBox(height: AppSpace.fourteen),
          _ProfileField(
            controller: _email,
            label: usingBackend ? 'Email (read-only)' : 'Email',
            keyboardType: TextInputType.emailAddress,
            readOnly: usingBackend,
          ),
          const SizedBox(height: AppSpace.fourteen),
          _ProfileField(
            controller: _phone,
            label: 'Phone',
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: AppSpace.xxl),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'Saving...' : 'Save changes'),
          ),
        ],
      ),
    );
  }
}

class _ProfileField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  final bool readOnly;
  const _ProfileField({
    required this.controller,
    required this.label,
    this.keyboardType,
    this.readOnly = false,
  });
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    readOnly: readOnly,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
    ),
  );
}

class AppPreferencesScreen extends ConsumerStatefulWidget {
  const AppPreferencesScreen({super.key});

  @override
  ConsumerState<AppPreferencesScreen> createState() =>
      _AppPreferencesScreenState();
}

class _AppPreferencesScreenState extends ConsumerState<AppPreferencesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_loadPrefs);
  }

  Future<void> _loadPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_prefLangKey);
      final savedCurrency = prefs.getString(_prefCurrencyKey);
      if (!mounted) return;
      if (savedLang != null) {
        ref.read(demoLanguageProvider.notifier).state = savedLang;
      }
      if (savedCurrency != null) {
        ref.read(demoCurrencyProvider.notifier).state = savedCurrency;
      }
    } catch (_) {}
  }

  Future<void> _saveString(String key, String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, value);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final language = ref.watch(demoLanguageProvider);
    final currency = ref.watch(demoCurrencyProvider);
    return AppScaffold(
      title: 'Language & currency',
      padding: EdgeInsets.zero,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.xxl),
        children: [
          const Text(
            'App preferences',
            style: TextStyle(fontSize: AppFontSize.f24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpace.xxl),
          DropdownButtonFormField<String>(
            initialValue: language,
            decoration: const InputDecoration(
              labelText: 'Language',
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: const ['English', 'French', 'Yoruba', 'Igbo']
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                ref.read(demoLanguageProvider.notifier).state = value;
                _saveString(_prefLangKey, value);
              }
            },
          ),
          const SizedBox(height: AppSpace.eighteen),
          DropdownButtonFormField<String>(
            initialValue: currency,
            decoration: const InputDecoration(
              labelText: 'Display currency',
              filled: true,
              fillColor: AppColors.surface,
            ),
            items: const ['USD', 'NGN', 'GBP', 'EUR']
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) {
                ref.read(demoCurrencyProvider.notifier).state = value;
                _saveString(_prefCurrencyKey, value);
              }
            },
          ),
          const SizedBox(height: AppSpace.fourteen),
          Text(
            'Selected: $language • $currency',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class NotificationPreferencesScreen extends ConsumerStatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  ConsumerState<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends ConsumerState<NotificationPreferencesScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(_loadNotifPrefs);
  }

  Future<void> _loadNotifPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefNotifsKey);
      if (raw == null || !mounted) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final current = ref.read(notificationPreferencesProvider);
        ref.read(notificationPreferencesProvider.notifier).state = {
          for (final entry in current.entries)
            entry.key: decoded[entry.key] is bool
                ? decoded[entry.key] as bool
                : entry.value,
        };
      }
    } catch (_) {}
  }

  Future<void> _saveNotifPrefs(Map<String, bool> next) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefNotifsKey, jsonEncode(next));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final preferences = ref.watch(notificationPreferencesProvider);
    return AppScaffold(
      title: 'Notification preferences',
      padding: EdgeInsets.zero,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.xl),
        children: [
          const Text(
            'Choose what SendR can notify you about.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.md),
          for (final entry in preferences.entries)
            Card(
              color: AppColors.surfaceSoft,
              child: SwitchListTile(
                title: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                value: entry.value,
                activeThumbColor: AppColors.primary,
                onChanged: (value) {
                  final next = {
                    ...preferences,
                    entry.key: value,
                  };
                  ref.read(notificationPreferencesProvider.notifier).state = next;
                  _saveNotifPrefs(next);
                },
              ),
            ),
        ],
      ),
    );
  }
}

class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  final _subject = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;
  bool _loadingCases = false;
  List<Map<String, dynamic>> _cases = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadCases);
  }

  @override
  void dispose() {
    _subject.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _loadCases() async {
    if (!ref.read(useBackendApiProvider)) return;
    final api = ref.read(apiClientProvider);
    final token = await api.tokenStorage.readAccessToken();
    if (token == null || token.isEmpty) return;
    if (mounted) setState(() => _loadingCases = true);
    try {
      final list = await api.get('/support') as List<dynamic>;
      if (!mounted) return;
      setState(() {
        _cases = list.whereType<Map<String, dynamic>>().toList();
      });
    } catch (_) {
      // Keep previous list on transient network error.
    } finally {
      if (mounted) setState(() => _loadingCases = false);
    }
  }

  Future<void> _submitSupport() async {
    final text = _message.text.trim();
    if (text.isEmpty || _sending) return;
    final subject = _subject.text.trim().isNotEmpty
        ? _subject.text.trim()
        : 'In-app Support Request';
    setState(() => _sending = true);
    try {
      if (ref.read(useBackendApiProvider)) {
        await ref.read(apiClientProvider).post(
          '/support',
          data: {
            'subject': subject,
            'message': text,
          },
        );
        await _loadCases();
      }
      if (!mounted) return;
      _subject.clear();
      _message.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Support request sent.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not send support request: $e')),
      );
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
    title: 'Help & support',
    padding: EdgeInsets.zero,
    body: ListView(
      padding: const EdgeInsets.all(AppSpace.xl),
      children: [
        const Text(
          'Frequently asked questions',
          style: TextStyle(fontSize: AppFontSize.f21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpace.md),
        const _FaqTile(
          question: 'How long does a transfer take?',
          answer:
              'Most demo transfers complete within a few minutes. You can follow each step in transaction details.',
        ),
        const _FaqTile(
          question: 'Where can I see the fees?',
          answer:
              'The fee and exchange rate are shown before you confirm a transfer.',
        ),
        const _FaqTile(
          question: 'Can I cancel a transfer?',
          answer:
              'Contact support as soon as possible if a transfer is still processing.',
        ),
        const SizedBox(height: AppSpace.xxl),
        const Text(
          'Contact support',
          style: TextStyle(fontSize: AppFontSize.f21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpace.sm),
        const Text(
          'Send us a message and our support team will follow up.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpace.md),
        TextField(
          key: const ValueKey('support-subject-field'),
          controller: _subject,
          decoration: const InputDecoration(
            hintText: 'Subject (optional)',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        TextField(
          key: const ValueKey('support-message-field'),
          controller: _message,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'How can we help?',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: AppSpace.md),
        FilledButton.icon(
          onPressed: _sending ? null : _submitSupport,
          icon: const Icon(Icons.send_rounded),
          label: Text(_sending ? 'Sending...' : 'Send message'),
        ),
        if (ref.watch(useBackendApiProvider)) ...[
          const SizedBox(height: AppSpace.xxl),
          const Text(
            'Your support requests',
            style: TextStyle(fontSize: AppFontSize.f18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: AppSpace.md),
          if (_loadingCases)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpace.lg),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_cases.isEmpty)
            const Text(
              'No support requests yet.',
              style: TextStyle(color: AppColors.textSecondary),
            )
          else
            for (final ticket in _cases)
              Card(
                color: AppColors.surfaceSoft,
                margin: const EdgeInsets.only(bottom: AppSpace.sm),
                child: ListTile(
                  title: Text(
                    '${ticket['subject'] ?? 'Support Request'}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${ticket['message'] ?? ''}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.sm,
                      vertical: AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      '${ticket['status'] ?? 'OPEN'}',
                      style: const TextStyle(
                        fontSize: AppFontSize.f11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ],
    ),
  );
}

class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;
  const _FaqTile({required this.question, required this.answer});
  @override
  Widget build(BuildContext context) => Card(
    color: AppColors.surfaceSoft,
    child: ExpansionTile(
      title: Text(
        question,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(AppSpace.lg, 0, AppSpace.lg, AppSpace.lg),
      children: [
        Text(
          answer,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.45),
        ),
      ],
    ),
  );
}

class PolicyScreen extends StatelessWidget {
  final String type;
  const PolicyScreen({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final isPrivacy = type == 'privacy';
    final title = isPrivacy ? 'Privacy policy' : 'Terms of service';
    final paragraphs = isPrivacy
        ? const [
            'We use the information you provide to create and secure your SendR account.',
            'Identity and transfer information is used to verify transactions, prevent fraud, and meet applicable requirements.',
            'This demo stores settings only in memory and does not submit your information to a financial service.',
          ]
        : const [
            'SendR is a remittance app demonstration. Transfer rates, payment methods, and transaction statuses shown here are for demonstration only.',
            'Always confirm recipient and account details before sending. A production service may apply different fees, limits, and settlement times.',
            'By using the demo, you understand that no real money is moved.',
          ];
    return AppScaffold(
      title: title,
      padding: EdgeInsets.zero,
      body: ListView(
        padding: const EdgeInsets.all(AppSpace.xxl),
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: AppFontSize.f25, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: AppSpace.sm),
          const Text(
            'Last updated October 2026',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpace.xxl),
          for (final paragraph in paragraphs) ...[
            Text(paragraph, style: const TextStyle(fontSize: AppFontSize.f15, height: 1.55)),
            const SizedBox(height: AppSpace.eighteen),
          ],
        ],
      ),
    );
  }
}
