import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../shared/theme/app_theme.dart';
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    appBar: AppBar(
      backgroundColor: AppTheme.backgroundColor,
      title: const Text('How SendR works'),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (value) => setState(() => _page = value),
              itemBuilder: (context, index) {
                final slide = _slides[index];
                return Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 112,
                        height: 112,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: .08),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          slide.$3,
                          size: 52,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Text(
                        slide.$1,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        slide.$2,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 16,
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
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: index == _page ? 22 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: index == _page
                      ? AppTheme.primaryColor
                      : AppTheme.dividerColor,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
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
    ),
  );
}

class AccountCreatedScreen extends StatelessWidget {
  const AccountCreatedScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppTheme.successColor,
                size: 88,
              ),
              const SizedBox(height: 24),
              const Text(
                'Your account is ready',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 10),
              const Text(
                'Your identity has been verified. You can now explore SendR and prepare your first transfer.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => context.go('/'),
                  child: const Text('Go to home'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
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
    ref.read(authServiceProvider.notifier).updateProfile(
      fullName: _name.text.trim(),
      email: _email.text.trim(),
      phone: _phone.text.trim(),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    appBar: AppBar(
      title: const Text('Personal details'),
      backgroundColor: AppTheme.backgroundColor,
    ),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Edit your details',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 24),
        _ProfileField(controller: _name, label: 'Full name'),
        const SizedBox(height: 14),
        _ProfileField(
          controller: _email,
          label: 'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 14),
        _ProfileField(
          controller: _phone,
          label: 'Phone',
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 24),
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
      fillColor: Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

class AppPreferencesScreen extends ConsumerWidget {
  const AppPreferencesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(demoLanguageProvider);
    final currency = ref.watch(demoCurrencyProvider);
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Language & currency'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'App preferences',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: language,
            decoration: const InputDecoration(
              labelText: 'Language',
              filled: true,
              fillColor: Colors.white,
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
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            initialValue: currency,
            decoration: const InputDecoration(
              labelText: 'Display currency',
              filled: true,
              fillColor: Colors.white,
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
          const SizedBox(height: 14),
          Text(
            'Selected: $language • $currency',
            style: const TextStyle(color: AppTheme.textSecondary),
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Notification preferences'),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Choose what SendR can notify you about.',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 12),
          for (final entry in preferences.entries)
            Card(
              color: Colors.white,
              child: SwitchListTile(
                title: Text(
                  entry.key,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                value: entry.value,
                activeThumbColor: AppTheme.primaryColor,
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    appBar: AppBar(
      title: const Text('Help & support'),
      backgroundColor: AppTheme.backgroundColor,
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Frequently asked questions',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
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
        const SizedBox(height: 24),
        const Text(
          'Contact support',
          style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        const Text(
          'Send us a message and our demo support team will follow up.',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _message,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            hintText: 'How can we help?',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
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
    color: Colors.white,
    child: ExpansionTile(
      title: Text(
        question,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Text(
          answer,
          style: const TextStyle(color: AppTheme.textSecondary, height: 1.45),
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
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppTheme.backgroundColor,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 8),
          const Text(
            'Last updated October 2026',
            style: TextStyle(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          for (final paragraph in paragraphs) ...[
            Text(paragraph, style: const TextStyle(fontSize: 15, height: 1.55)),
            const SizedBox(height: 18),
          ],
        ],
      ),
    );
  }
}

class OfflineScreen extends StatelessWidget {
  const OfflineScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppTheme.backgroundColor,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 72,
                color: AppTheme.textSecondary,
              ),
              const SizedBox(height: 20),
              const Text(
                'You’re offline',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              const Text(
                'Check your internet connection, then try again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go('/'),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
