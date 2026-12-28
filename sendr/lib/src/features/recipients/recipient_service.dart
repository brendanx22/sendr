import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/config/corridor_config.dart';
import '../../core/network/api_client.dart';
import '../transfer/data/transfer_models.dart';
import 'recipient.dart';

/// A bank the receive country's payout rails support.
class Bank {
  final String id;
  final String name;
  final String country;

  const Bank({required this.id, required this.name, required this.country});
}

abstract class RecipientService {
  Future<List<Recipient>> list();
  Future<Recipient> add(NewRecipient recipient);
  Future<void> remove(String id);
  Future<void> toggleFavourite(String id);
  Future<AccountNameResult> resolveAccountName({
    required String bankId,
    required String accountNumber,
  });
  Future<List<Bank>> banksFor(String countryIso);
}

/// Mock bank directory per receive country.
const _banks = <String, List<Bank>>{
  'NG': [
    Bank(id: 'gtb', name: 'GTBank', country: 'NG'),
    Bank(id: 'zenith', name: 'Zenith Bank', country: 'NG'),
    Bank(id: 'access', name: 'Access Bank', country: 'NG'),
    Bank(id: 'firstbank', name: 'First Bank', country: 'NG'),
    Bank(id: 'uba', name: 'UBA', country: 'NG'),
    Bank(id: 'stanbic', name: 'Stanbic IBTC', country: 'NG'),
  ],
  'GH': [
    Bank(id: 'gh-gcb', name: 'GCB Bank', country: 'GH'),
    Bank(id: 'gh-ecobank', name: 'Ecobank Ghana', country: 'GH'),
    Bank(id: 'gh-std', name: 'Standard Chartered', country: 'GH'),
    Bank(id: 'gh-fb', name: 'Fidelity Bank', country: 'GH'),
  ],
  'KE': [
    Bank(id: 'ke-kcb', name: 'KCB Bank', country: 'KE'),
    Bank(id: 'ke-equity', name: 'Equity Bank', country: 'KE'),
    Bank(id: 'ke-coop', name: 'Co-operative Bank', country: 'KE'),
    Bank(id: 'ke-absa', name: 'Absa Bank Kenya', country: 'KE'),
  ],
};

/// Mock recipient store: in-memory with simulated latency. Recipients are
/// demo data; persist via shared_preferences when a real backend lands.
class MockRecipientService implements RecipientService {
  MockRecipientService() {
    _recipients.addAll([
      Recipient(
        id: 'r1',
        name: 'Aisha Bello',
        bankName: 'GTBank',
        bankId: 'gtb',
        accountNumber: '0123456781',
        country: 'NG',
        relationship: 'Family',
        isFavourite: true,
        lastUsedAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
      Recipient(
        id: 'r2',
        name: 'Tunde Okafor',
        bankName: 'Zenith Bank',
        bankId: 'zenith',
        accountNumber: '9876543210',
        country: 'NG',
        relationship: 'Friend',
      ),
      Recipient(
        id: 'r3',
        name: 'Mama Ngozi',
        bankName: 'Access Bank',
        bankId: 'access',
        accountNumber: '1122334455',
        country: 'NG',
        relationship: 'Family',
        isFavourite: true,
      ),
    ]);
  }

  final _random = Random();
  final _recipients = <Recipient>[];
  static const _uuid = Uuid();

  Duration _latency() => Duration(milliseconds: 400 + _random.nextInt(500));

  String _plausibleName(String accountNumber) {
    const first = ['Chidi', 'Amara', 'Ngozi', 'Emeka', 'Funke', 'Ibrahim'];
    const last = ['Eze', 'Okafor', 'Bello', 'Adeyemi', 'Nwosu', 'Danladi'];
    final seed = accountNumber.hashCode.abs();
    return '${first[seed % first.length]} ${last[(seed ~/ 7) % last.length]}';
  }

  @override
  Future<List<Recipient>> list() async {
    await Future.delayed(_latency());
    final sorted = [..._recipients]
      ..sort((a, b) {
        if (a.isFavourite != b.isFavourite) return a.isFavourite ? -1 : 1;
        final au = a.lastUsedAt, bu = b.lastUsedAt;
        if (au == null && bu == null) return a.name.compareTo(b.name);
        if (au == null) return 1;
        if (bu == null) return -1;
        return bu.compareTo(au);
      });
    return sorted;
  }

  @override
  Future<Recipient> add(NewRecipient r) async {
    await Future.delayed(_latency());
    final recipient = Recipient(
      id: _uuid.v4(),
      name: r.name,
      bankName: r.bankName,
      bankId: r.bankId.isEmpty ? null : r.bankId,
      accountNumber: r.accountNumber,
      country: r.receiveCountry,
      relationship: r.relationship,
      payoutMethod: r.payoutMethod,
      receiveCountry: r.receiveCountry,
      provider: r.provider,
      phoneNumber: r.phoneNumber,
      nickname: r.nickname,
    );
    _recipients.add(recipient);
    return recipient;
  }

  @override
  Future<void> remove(String id) async {
    await Future.delayed(_latency());
    _recipients.removeWhere((r) => r.id == id);
  }

  @override
  Future<void> toggleFavourite(String id) async {
    await Future.delayed(const Duration(milliseconds: 200));
    final i = _recipients.indexWhere((r) => r.id == id);
    if (i >= 0) {
      _recipients[i] = _recipients[i].copyWith(
        isFavourite: !_recipients[i].isFavourite,
      );
    }
  }

  @override
  Future<AccountNameResult> resolveAccountName({
    required String bankId,
    required String accountNumber,
  }) async {
    await Future.delayed(_latency());
    final digits = accountNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty || digits == '0' * digits.length) {
      throw const TransferException(
        TransferErrorKind.accountNotFound,
        'We could not find an account with that number.',
      );
    }
    // Names containing "Test" resolve to themselves so QA can predict the
    // outcome; everything else gets a plausible Nigerian-style name.
    if (accountNumber.contains('Test')) {
      return const AccountNameResult(accountName: 'Test User');
    }
    return AccountNameResult(accountName: _plausibleName(digits));
  }

  @override
  Future<List<Bank>> banksFor(String countryIso) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _banks[countryIso] ?? const [];
  }
}

class ApiRecipientService implements RecipientService {
  ApiRecipientService(this._api);

  final ApiClient _api;

  Recipient _fromJson(Map<String, dynamic> j) => Recipient(
    id: j['id'] as String,
    name: j['fullName'] as String,
    bankName: j['bankName'] as String,
    bankId: j['bankCode'] as String?,
    accountNumber: j['accountNumber'] as String,
    country: j['countryCode'] as String?,
    receiveCountry: j['countryCode'] as String? ?? 'NG',
    relationship: j['relationship'] as String?,
    isFavourite: j['isFavourite'] == true,
    payoutMethod: PayoutMethodType.bank,
  );

  @override
  Future<List<Recipient>> list() async {
    final list = await _api.get('/beneficiaries') as List<dynamic>;
    return [for (final item in list) _fromJson(item as Map<String, dynamic>)];
  }

  @override
  Future<Recipient> add(NewRecipient r) async {
    final data =
        await _api.post(
              '/beneficiaries',
              data: {
                'countryCode': r.receiveCountry,
                'payoutMethod': 'BANK',
                'bankCode': r.bankId,
                'accountNumber': r.accountNumber,
                if (r.name.trim().isNotEmpty) 'fullName': r.name.trim(),
                if (r.relationship != null) 'relationship': r.relationship,
              },
            )
            as Map<String, dynamic>;
    return _fromJson(data);
  }

  @override
  Future<void> remove(String id) async {
    await _api.delete('/beneficiaries/$id');
  }

  @override
  Future<void> toggleFavourite(String id) async {
    final current =
        await _api.get('/beneficiaries/$id') as Map<String, dynamic>;
    final nextFav = !(current['isFavourite'] == true);
    await _api.patch('/beneficiaries/$id', data: {'isFavourite': nextFav});
  }

  @override
  Future<AccountNameResult> resolveAccountName({
    required String bankId,
    required String accountNumber,
  }) async {
    try {
      final data =
          await _api.post(
                '/beneficiaries/resolve-account',
                data: {
                  'countryCode': 'NG',
                  'bankCode': bankId,
                  'accountNumber': accountNumber,
                },
              )
              as Map<String, dynamic>;
      return AccountNameResult(
        accountName: data['accountName'] as String,
        verified: data['verified'] == true,
      );
    } on ApiException catch (e) {
      if (e.code == 'ACCOUNT_NOT_FOUND' || e.statusCode == 404) {
        throw TransferException(TransferErrorKind.accountNotFound, e.message);
      }
      throw TransferException(TransferErrorKind.networkError, e.message);
    }
  }

  @override
  Future<List<Bank>> banksFor(String countryIso) async {
    final data =
        await _api.get(
              '/beneficiaries/banks',
              queryParameters: {'country': countryIso},
            )
            as Map<String, dynamic>;
    final banks = data['banks'] as List<dynamic>? ?? const [];
    return [
      for (final b in banks)
        Bank(
          id: (b as Map<String, dynamic>)['code'] as String,
          name: b['name'] as String,
          country: b['countryCode'] as String,
        ),
    ];
  }
}

final recipientServiceProvider = Provider<RecipientService>((ref) {
  if (ref.watch(useBackendApiProvider)) {
    return ApiRecipientService(ref.watch(apiClientProvider));
  }
  return MockRecipientService();
});

/// Convenience list provider for screens that just need the recipients.
final recipientsListProvider = FutureProvider<List<Recipient>>(
  (ref) => ref.watch(recipientServiceProvider).list(),
);
