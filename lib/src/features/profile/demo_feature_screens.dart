import 'package:flutter/material.dart';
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
                      : AppColors.border,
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

  @override
  void initState() {
    super.initState();
    final profile = ref.read(demoProfileProvider);
    _name = TextEditingController(text: profile.name);
    _email = TextEditingController(text: profile.email);
    _phone = TextEditingController(text: profile.phone);
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty ||
        !_email.text.contains('@') ||
        _phone.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a name, valid email, and phone number.'),
        ),
      );
      return;
    }
    ref.read(demoProfileProvider.notifier).state = DemoProfile(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) => AppScaffold(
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
          label: 'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: AppSpace.fourteen),
        _ProfileField(
          controller: _phone,
          label: 'Phone',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: AppSpace.xxl),
        FilledButton(onPressed: _save, child: const Text('Save changes')),
      ],
    ),
  );
}

class _ProfileField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType? keyboardType;
  const _ProfileField({
    required this.controller,
    required this.label,
    this.keyboardType,
  });
  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
    ),
  );
}

class AppPreferencesScreen extends ConsumerWidget {
  const AppPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

class NotificationPreferencesScreen extends ConsumerWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              color: AppColors.card,
              child: SwitchListTile(
                title: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                value: entry.value,
                activeThumbColor: AppColors.primary,
                onChanged: (value) {
                  ref.read(notificationPreferencesProvider.notifier).state = {
                    ...preferences,
                    entry.key: value,
                  };
                },
              ),
            ),
        ],
      ),
    );
  }
}

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _message = TextEditingController();
  @override
  void dispose() {
    _message.dispose();
    super.dispose();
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
          'Send us a message and our demo support team will follow up.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpace.md),
        TextField(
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
          onPressed: () {
            if (_message.text.trim().isEmpty) return;
            _message.clear();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Support request sent.')),
            );
          },
          icon: const Icon(Icons.send_rounded),
          label: const Text('Send message'),
        ),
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
    color: AppColors.card,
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

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});
  @override
  Widget build(BuildContext context) => AppScaffold(
    showAppBar: false,
    padding: EdgeInsets.zero,
    body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.twentyeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 72,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpace.xl),
              const Text(
                'You’re offline',
                style: TextStyle(fontSize: AppFontSize.f25, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: AppSpace.sm),
              const Text(
                'Check your internet connection, then try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpace.xxl),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
  );
}
