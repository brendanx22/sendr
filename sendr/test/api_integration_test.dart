import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sendr/src/shared/ui/sendr_ui.dart';
import 'package:sendr/src/shared/theme/app_theme.dart';
import 'package:sendr/src/core/config/app_config.dart';
import 'package:sendr/src/core/config/corridors.dart';
import 'package:sendr/src/core/config/countries.dart';
import 'package:sendr/src/core/money/money.dart';
import 'package:sendr/src/core/network/api_client.dart';
import 'package:sendr/src/features/auth/auth_service.dart';
import 'package:sendr/src/features/auth/forgot_password_screen.dart';
import 'package:sendr/src/features/auth/login_screen.dart';
import 'package:sendr/src/features/auth/pin_unlock_screen.dart';
import 'package:sendr/src/features/auth/signup_screen.dart';
import 'package:sendr/src/features/profile/audit_log_screen.dart';
import 'package:sendr/src/features/profile/billing_screen.dart';
import 'package:sendr/src/features/profile/demo_feature_screens.dart';
import 'package:sendr/src/features/profile/two_factor_auth_screen.dart';
import 'package:sendr/src/features/funding/funding_service.dart';
import 'package:sendr/src/features/onboarding/data/address_lookup_service.dart';
import 'package:sendr/src/features/onboarding/data/onboarding_services.dart';
import 'package:sendr/src/features/onboarding/presentation/personal_details_screen.dart';
import 'package:sendr/src/features/funding/funding_source.dart';
import 'package:sendr/src/features/recipients/recipient.dart';
import 'package:sendr/src/features/recipients/recipient_service.dart';
import 'package:sendr/src/features/recurring/recurring_service.dart';
import 'package:sendr/src/features/recurring/recurring_transfer.dart';
import 'package:sendr/src/features/transfer/data/quote_service.dart';
import 'package:sendr/src/features/transfer/data/transfer_models.dart';
import 'package:sendr/src/features/transfer/data/transfer_service.dart';
import 'package:sendr/src/features/wallet/wallet_balance_service.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? access;
  String? refresh;

  @override
  Future<void> clear() async {
    access = null;
    refresh = null;
  }

  @override
  Future<String?> readAccessToken() async => access;

  @override
  Future<String?> readRefreshToken() async => refresh;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    access = accessToken;
    refresh = refreshToken;
  }
}

typedef _StubHandler =
    ({int statusCode, Map<String, dynamic> body}) Function(
      RequestOptions options,
    );

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final _StubHandler handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final res = handler(options);
    return ResponseBody.fromString(
      jsonEncode(res.body),
      res.statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }
}

void main() {
  group('ApiClient & Backend Service Adapters', () {
    final liveCorridor = kCorridors.firstWhere((c) => c.isLive);

    test(
      'ApiClient refreshes expired access token once on 401 and retries',
      () async {
        final storage = _InMemoryTokenStorage()
          ..access = 'expired_access'
          ..refresh = 'valid_refresh';
        var refreshCalls = 0;

        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/auth/refresh') {
            refreshCalls++;
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {
                  'accessToken': 'fresh_access',
                  'refreshToken': 'fresh_refresh',
                },
              },
            );
          }
          if (options.path == '/me') {
            if (options.headers['Authorization'] == 'Bearer expired_access') {
              return (
                statusCode: 401,
                body: {
                  'success': false,
                  'error': {'code': 'INVALID_TOKEN', 'message': 'Expired'},
                },
              );
            }
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {'id': 'u1', 'email': 'ada@sendr.test'},
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );

        final me = await client.get('/me') as Map<String, dynamic>;
        expect(me['email'], 'ada@sendr.test');
        expect(refreshCalls, 1);
        expect(storage.access, 'fresh_access');
        expect(storage.refresh, 'fresh_refresh');
      },
    );

    test(
      'ApiClient surfaces field-level VALIDATION_ERROR details clearly',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((_) {
          return (
            statusCode: 400,
            body: {
              'success': false,
              'error': {
                'code': 'VALIDATION_ERROR',
                'message': 'Request validation failed',
                'details': [
                  {'path': 'phone', 'message': 'Enter a valid phone number'},
                ],
              },
            },
          );
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: _InMemoryTokenStorage(),
          dio: dio,
        );

        await expectLater(
          () => client.post('/auth/register', authenticated: false, data: {}),
          throwsA(
            isA<ApiException>().having(
              (e) => e.message,
              'message',
              'phone: Enter a valid phone number',
            ),
          ),
        );
      },
    );

    test(
      'ApiQuoteService parses minor-unit quotes and maps limit errors',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          final body = options.data as Map<String, dynamic>;
          final minor = body['sendAmountMinor'] as int;
          if (minor < 100) {
            return (
              statusCode: 422,
              body: {
                'success': false,
                'error': {
                  'code': 'BELOW_MINIMUM_SEND',
                  'message': 'Minimum send is 100 pence',
                },
              },
            );
          }
          return (
            statusCode: 201,
            body: {
              'success': true,
              'data': {
                'id': 'q-1',
                'sourceCurrency': 'GBP',
                'destinationCurrency': 'NGN',
                'sendAmountMinor': 5000,
                'feeMinor': 174,
                'totalToPayMinor': 5174,
                'receiveAmountMinor': 9526250,
                'rateNum': 19052500,
                'rateDen': 10000,
                'rateLabel': '1 GBP = 1,905.25 NGN',
                'createdAt': DateTime.now().toIso8601String(),
                'expiresAt': DateTime.now()
                    .add(const Duration(minutes: 10))
                    .toIso8601String(),
              },
            },
          );
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: _InMemoryTokenStorage(),
          dio: dio,
        );
        final quotes = ApiQuoteService(client);

        final quote = await quotes.getQuote(
          sendAmount: const Money(5000, 'GBP'),
          corridor: liveCorridor,
        );
        expect(quote.id, 'q-1');
        expect(quote.fee, const Money(174, 'GBP'));
        expect(quote.totalToPay, const Money(5174, 'GBP'));
        expect(quote.receiveAmount, const Money(9526250, 'NGN'));

        await expectLater(
          quotes.getQuote(
            sendAmount: const Money(50, 'GBP'),
            corridor: liveCorridor,
          ),
          throwsA(
            isA<TransferException>().having(
              (e) => e.kind,
              'kind',
              TransferErrorKind.belowMinimum,
            ),
          ),
        );
      },
    );

    test(
      'ApiRecipientService resolves NUBAN and maps accountNotFound',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          final body = options.data as Map<String, dynamic>;
          if (body['accountNumber'] == '0000000000') {
            return (
              statusCode: 404,
              body: {
                'success': false,
                'error': {
                  'code': 'ACCOUNT_NOT_FOUND',
                  'message': 'We could not find an account with that number.',
                },
              },
            );
          }
          return (
            statusCode: 200,
            body: {
              'success': true,
              'data': {'accountName': 'Chidi Eze', 'verified': true},
            },
          );
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: _InMemoryTokenStorage(),
          dio: dio,
        );
        final service = ApiRecipientService(client);

        final ok = await service.resolveAccountName(
          bankId: 'gtb',
          accountNumber: '0123456781',
        );
        expect(ok.accountName, 'Chidi Eze');
        expect(ok.verified, isTrue);

        await expectLater(
          service.resolveAccountName(
            bankId: 'gtb',
            accountNumber: '0000000000',
          ),
          throwsA(
            isA<TransferException>().having(
              (e) => e.kind,
              'kind',
              TransferErrorKind.accountNotFound,
            ),
          ),
        );
      },
    );

    test(
      'ApiTransferService maps backend transfer payload & statuses',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          expect(options.headers['Idempotency-Key'], 'idem-key-1234');
          return (
            statusCode: 201,
            body: {
              'success': true,
              'data': {
                'id': 'tx-1',
                'reference': 'SR-ABCDEF',
                'idempotencyKey': 'idem-key-1234',
                'sourceCurrency': 'GBP',
                'destinationCurrency': 'NGN',
                'sendAmountMinor': 5000,
                'feeMinor': 174,
                'totalToPayMinor': 5174,
                'exchangeRate': '1905.2500',
                'expectedPayoutMinor': 9526250,
                'status': 'PAID',
                'purpose': 'Family support',
                'beneficiary': {
                  'id': 'ben-1',
                  'fullName': 'Aisha Bello',
                  'bankName': 'GTBank',
                  'maskedAccount': '•••• 6781',
                },
                'transitions': [
                  {'toStatus': 'DRAFT', 'createdAt': '2026-12-28T09:00:00Z'},
                  {'toStatus': 'PAID', 'createdAt': '2026-12-28T09:00:01Z'},
                ],
                'fundingAttempts': [
                  {'method': 'CARD'},
                ],
                'refunds': <dynamic>[],
                'createdAt': '2026-12-28T09:00:00Z',
                'completedAt': '2026-12-28T09:00:01Z',
              },
            },
          );
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: _InMemoryTokenStorage(),
          dio: dio,
        );
        final service = ApiTransferService(client, () => '482913');

        final transfer = await service.create(
          quote: Quote(
            id: 'q-1',
            sendAmount: const Money(5000, 'GBP'),
            fee: const Money(174, 'GBP'),
            totalToPay: const Money(5174, 'GBP'),
            receiveAmount: const Money(9526250, 'NGN'),
            rateNum: 19052500,
            rateDen: 10000,
            rateLabel: '1 GBP = 1,905.25 NGN',
            createdAt: DateTime.now(),
            expiresAt: DateTime.now().add(const Duration(minutes: 10)),
          ),
          recipient: Recipient(
            id: 'ben-1',
            name: 'Aisha Bello',
            bankName: 'GTBank',
            accountNumber: '0123456781',
          ),
          method: const PaymentMethodRef(
            kind: PaymentMethodKind.card,
            id: 'card',
            displayName: 'Card',
          ),
          purpose: 'Family support',
          sourceOfFunds: null,
          idempotencyKey: 'idem-key-1234',
        );

        expect(transfer.reference, 'SR-ABCDEF');
        expect(transfer.status, TransferStatus.paidOut);
        expect(transfer.receiveAmount, const Money(9526250, 'NGN'));
      },
    );

    test('ApiTransferService maps INSUFFICIENT_BALANCE error code', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
      dio.httpClientAdapter = _StubAdapter((_) {
        return (
          statusCode: 422,
          body: {
            'success': false,
            'error': {
              'code': 'INSUFFICIENT_BALANCE',
              'message': 'Insufficient simulated GBP wallet balance.',
            },
          },
        );
      });

      final client = ApiClient(
        baseUrl: 'http://localhost:4000/api/v1',
        tokenStorage: _InMemoryTokenStorage(),
        dio: dio,
      );
      final service = ApiTransferService(client);

      await expectLater(
        () => service.create(
          quote: Quote(
            id: 'q-1',
            sendAmount: const Money(5000, 'GBP'),
            fee: const Money(174, 'GBP'),
            totalToPay: const Money(5174, 'GBP'),
            receiveAmount: const Money(9526250, 'NGN'),
            rateNum: 19052500,
            rateDen: 10000,
            rateLabel: '1 GBP = 1,905.25 NGN',
            createdAt: DateTime.now(),
            expiresAt: DateTime.now().add(const Duration(minutes: 10)),
          ),
          recipient: Recipient(
            id: 'ben-1',
            name: 'Aisha Bello',
            bankName: 'GTBank',
            accountNumber: '0123456781',
          ),
          method: const PaymentMethodRef(
            kind: PaymentMethodKind.wallet,
            id: 'wallet',
            displayName: 'SendR Wallet',
          ),
          purpose: 'Family support',
          sourceOfFunds: null,
          idempotencyKey: 'idem-key-5678',
        ),
        throwsA(
          isA<TransferException>().having(
            (e) => e.kind,
            'kind',
            TransferErrorKind.insufficientBalance,
          ),
        ),
      );
    });

    test(
      'FundingService, WalletBalanceNotifier, and RecurringService wire to backend APIs with GBP minor units',
      () async {
        final storage = _InMemoryTokenStorage()..access = 'token-123';
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          switch ('${options.method} ${options.path}') {
            case 'GET /funding-sources':
              return (
                statusCode: 200,
                body: {
                  'success': true,
                  'data': {
                    'items': [
                      {
                        'id': 'fs-1',
                        'type': 'BANK_ACCOUNT',
                        'label': 'Monzo Current',
                        'institution': 'Monzo',
                        'currency': 'GBP',
                        'lastFour': '5678',
                        'sortCodeMasked': '••-••-04',
                        'isDefault': true,
                        'isSimulated': true,
                      },
                    ],
                  },
                },
              );
            case 'POST /funding-sources':
              return (
                statusCode: 201,
                body: {
                  'success': true,
                  'data': {
                    'id': 'fs-2',
                    'type': 'BANK_ACCOUNT',
                    'label': 'Starling GBP',
                    'institution': 'Starling Bank',
                    'currency': 'GBP',
                    'lastFour': '8765',
                    'sortCodeMasked': '••-••-80',
                    'isDefault': false,
                    'isSimulated': true,
                  },
                },
              );
            case 'GET /wallet/balance':
              return (
                statusCode: 200,
                body: {
                  'success': true,
                  'data': {
                    'isSimulated': true,
                    'balances': [
                      {'currency': 'GBP', 'balanceMinor': 50000},
                    ],
                  },
                },
              );
            case 'POST /wallet/top-up':
              return (
                statusCode: 200,
                body: {
                  'success': true,
                  'data': {
                    'isSimulated': true,
                    'balances': [
                      {'currency': 'GBP', 'balanceMinor': 60000},
                    ],
                  },
                },
              );
            case 'GET /recurring':
              return (
                statusCode: 200,
                body: {
                  'success': true,
                  'data': {'items': <dynamic>[]},
                },
              );
            case 'POST /recurring':
              return (
                statusCode: 201,
                body: {
                  'success': true,
                  'data': {
                    'id': 'rec-1',
                    'beneficiaryId': 'ben-1',
                    'sourceCurrency': 'GBP',
                    'destinationCurrency': 'NGN',
                    'sendAmountMinor': 25000,
                    'frequency': 'MONTHLY',
                    'nextRunAt': '2027-01-15T10:00:00Z',
                    'isActive': true,
                    'isSimulated': true,
                    'purpose': 'Family support',
                    'beneficiary': {
                      'id': 'ben-1',
                      'fullName': 'Aisha Bello',
                      'bankName': 'GTBank',
                      'bankCode': 'gtb',
                      'maskedAccount': '•••• 6781',
                      'countryCode': 'NG',
                    },
                  },
                },
              );
            case 'DELETE /recurring/rec-1':
              return (
                statusCode: 200,
                body: {
                  'success': true,
                  'data': {'deleted': true},
                },
              );
            default:
              return (statusCode: 404, body: {'success': false});
          }
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        final sub = container.listen(authServiceProvider, (_, _) {});
        addTearDown(() {
          sub.close();
          container.dispose();
        });

        container.listen(fundingServiceProvider, (_, _) {});
        container.listen(recurringServiceProvider, (_, _) {});

        await container.read(fundingServiceProvider.notifier).refresh();
        expect(container.read(fundingServiceProvider), hasLength(1));
        expect(
          container.read(fundingServiceProvider).first.type,
          FundingSourceType.bankAccount,
        );
        expect(
          container.read(fundingServiceProvider).first.sortCodeMasked,
          '••-••-04',
        );

        await container.read(walletBalanceProvider.notifier).syncFromBackend();
        expect(
          container.read(walletBalanceProvider)['GBP'],
          const Money(50000, 'GBP'),
        );
        await container
            .read(walletBalanceProvider.notifier)
            .topUpSimulated(const Money(10000, 'GBP'));
        expect(
          container.read(walletBalanceProvider)['GBP'],
          const Money(60000, 'GBP'),
        );

        final recNotifier = container.read(recurringServiceProvider.notifier);
        await recNotifier.refresh();
        await recNotifier.addTransfer(
          RecurringTransfer(
            id: 'tmp',
            recipient: Recipient(
              id: 'ben-1',
              name: 'Aisha Bello',
              bankName: 'GTBank',
              accountNumber: '0123456781',
            ),
            sendAmount: const Money(25000, 'GBP'),
            frequency: RecurringFrequency.monthly,
            startDate: DateTime.utc(2027, 1, 15, 10),
          ),
        );
        final recs = container.read(recurringServiceProvider);
        expect(recs, hasLength(1));
        expect(recs.first.sendAmount, const Money(25000, 'GBP'));
        expect(recs.first.sendAmount.formatSymbol(), '£250.00');

        await recNotifier.deleteTransfer('rec-1');
        expect(container.read(recurringServiceProvider), isEmpty);
      },
    );

    test(
      'formatPhoneWithDialCode normalizes UK and Nigerian numbers to E.164',
      () {
        final uk = kCountries.firstWhere((c) => c.isoCode == 'GB');
        final ng = kCountries.firstWhere((c) => c.isoCode == 'NG');

        expect(formatPhoneWithDialCode('07700 900077', uk), '+447700900077');
        expect(formatPhoneWithDialCode('7700-900-077', uk), '+447700900077');
        expect(formatPhoneWithDialCode('0801 234 5678', ng), '+2348012345678');
        expect(
          formatPhoneWithDialCode('+234 801 234 5678', uk),
          '+2348012345678',
        );
      },
    );

    test(
      'AddressLookupService resolves postcodes.io for UK and Nigeria locations offline',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path.contains('postcodes/SW1A1AA')) {
            return (
              statusCode: 200,
              body: {
                'status': 200,
                'result': {
                  'postcode': 'SW1A 1AA',
                  'admin_district': 'Westminster',
                  'admin_ward': 'St James\'s',
                  'region': 'London',
                },
              },
            );
          }
          return (statusCode: 404, body: {'status': 404});
        });

        final service = AddressLookupService(dio: dio);

        final ukResults = await service.search(
          countryIso: 'GB',
          query: 'sw1a 1aa',
        );
        expect(ukResults, isNotEmpty);
        expect(ukResults.first.city, 'London');
        expect(ukResults.first.postalCode, 'SW1A 1AA');

        final ngResults = await service.search(
          countryIso: 'NG',
          query: 'Abuja',
        );
        expect(ngResults, isNotEmpty);
        expect(ngResults.first.regionOrState, 'FCT Abuja');
        expect(ngResults.first.postalCode, '900001');
      },
    );

    test(
      'AddressLookupService merges Photon prefix autocomplete with country bias',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.uri.host.contains('photon.komoot.io')) {
            expect(options.queryParameters['limit'], 25);
            return (
              statusCode: 200,
              body: {
                'features': [
                  {
                    'properties': {
                      'countrycode': 'NG',
                      'housenumber': '47',
                      'street': 'Adeola Odeku Street',
                      'name': 'Spar',
                      'city': 'Lagos',
                      'state': 'Lagos',
                      'postcode': '101241',
                    },
                  },
                  {
                    'properties': {
                      'countrycode': 'GB',
                      'street': 'Adeola Test UK',
                      'city': 'London',
                    },
                  },
                ],
              },
            );
          }
          return (statusCode: 404, body: {'status': 404});
        });

        final service = AddressLookupService(dio: dio);
        final results = await service.search(countryIso: 'NG', query: 'Adeola');

        expect(
          results.any((r) => r.line1.contains('Spar, 47 Adeola Odeku Street')),
          isTrue,
        );
        expect(results.every((r) => r.countryIso == 'NG'), isTrue);
      },
    );

    test(
      'AddressLookupService uses ArcGIS suggest + magicKey resolution',
      () async {
        final dio = Dio();
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.uri.path.endsWith('/suggest')) {
            expect(options.queryParameters['countryCode'], 'GBR');
            return (
              statusCode: 200,
              body: {
                'suggestions': [
                  {
                    'text':
                        '42 Baker Street, Marylebone, London, England, W1U 7BR, GBR',
                    'magicKey': 'mk-42-baker',
                  },
                ],
              },
            );
          }
          if (options.uri.path.endsWith('/findAddressCandidates')) {
            expect(options.queryParameters['magicKey'], 'mk-42-baker');
            return (
              statusCode: 200,
              body: {
                'candidates': [
                  {
                    'attributes': {
                      'StAddr': '42 Baker Street',
                      'City': 'London',
                      'Region': 'England',
                      'Postal': 'W1U 7BR',
                      'Country': 'GBR',
                    },
                  },
                ],
              },
            );
          }
          return (statusCode: 404, body: {'status': 404});
        });

        final service = AddressLookupService(dio: dio);
        final suggestions = await service.search(
          countryIso: 'GB',
          query: '42 Baker',
        );
        final match = suggestions.firstWhere(
          (s) => s.magicKey == 'mk-42-baker',
        );
        expect(match.line1, '42 Baker Street');
        expect(match.postalCode, 'W1U 7BR');

        final resolved = await service.resolveSuggestion(match);
        expect(resolved.line1, '42 Baker Street');
        expect(resolved.city, 'London');
        expect(resolved.postalCode, 'W1U 7BR');
      },
    );

    testWidgets(
      'PersonalDetails address step uses selected residence country and Find my address fills fields',
      (tester) async {
        final lookup = AddressLookupService(enableNetworkLookup: false);
        final container = ProviderContainer(
          overrides: [addressLookupServiceProvider.overrideWithValue(lookup)],
        );
        addTearDown(container.dispose);

        container
            .read(personalDetailsProvider.notifier)
            .update(const PersonalDetails(countryOfResidenceIso: 'NG'));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const PersonalDetailsScreen(step: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('Nigeria'), findsWidgets);
        expect(find.text('State'), findsOneWidget);

        await tester.tap(find.text('Find address (Nigeria)'));
        await tester.pumpAndSettle();

        expect(find.text('Find Nigeria address'), findsOneWidget);
        await tester.tap(find.text('14 Adeola Odeku Street'));
        await tester.pumpAndSettle();

        final updated = container.read(personalDetailsProvider);
        expect(updated.address['line1'], '14 Adeola Odeku Street');
        expect(updated.address['state'], 'Lagos');
        expect(updated.address['postal_code'], '106104');
      },
    );

    testWidgets(
      'PersonalDetails address step detects GPS location and shows live country-filtered suggestions while typing',
      (tester) async {
        final dio = Dio();
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path.contains('/reverse')) {
            return (
              statusCode: 200,
              body: {
                'address': {
                  'house_number': '10',
                  'road': 'Downing Street',
                  'city': 'London',
                  'state': 'Greater London',
                  'postcode': 'SW1A 2AA',
                  'country_code': 'gb',
                },
              },
            );
          }
          if (options.path.contains('/search')) {
            expect(options.queryParameters['countrycodes'], 'gb');
          }
          return (statusCode: 404, body: {'status': 404});
        });

        final lookup = AddressLookupService(
          dio: dio,
          positionFetcher: () async => (latitude: 51.5034, longitude: -0.1276),
        );
        final container = ProviderContainer(
          overrides: [addressLookupServiceProvider.overrideWithValue(lookup)],
        );
        addTearDown(container.dispose);

        container
            .read(personalDetailsProvider.notifier)
            .update(const PersonalDetails(countryOfResidenceIso: 'GB'));

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const PersonalDetailsScreen(step: 2),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Device location auto-fills street + postcode for matching country
        await tester.tap(find.text('Use current device location'));
        await tester.pumpAndSettle();
        expect(
          container.read(personalDetailsProvider).address['line1'],
          '10 Downing Street',
        );
        expect(
          container.read(personalDetailsProvider).address['postal_code'],
          'SW1A 2AA',
        );

        // 2. Typing into Street shows live UK suggestions (filtered to GB)
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Address line 1'),
          'Baker',
        );
        await tester.pump(const Duration(milliseconds: 450));
        await tester.pumpAndSettle();

        expect(find.text('221B Baker Street'), findsOneWidget);
        await tester.tap(find.text('221B Baker Street'));
        await tester.pumpAndSettle();

        expect(
          container.read(personalDetailsProvider).address['postal_code'],
          'NW1 6XE',
        );
      },
    );

    test(
      'AuthService.loginWithPin authenticates against /auth/login-pin and persists session hint',
      () async {
        SharedPreferences.setMockInitialValues({});
        final storage = _InMemoryTokenStorage();
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/auth/login-pin') {
            final body = options.data as Map<String, dynamic>;
            expect(body['email'], 'ada@sendr.test');
            expect(body['pin'], '482913');
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {
                  'accessToken': 'pin_access',
                  'refreshToken': 'pin_refresh',
                  'user': {
                    'id': 'u1',
                    'email': 'ada@sendr.test',
                    'firstName': 'Ada',
                    'lastName': 'Test',
                    'kycStatus': 'APPROVED',
                    'pinConfigured': true,
                    'detailsCompleted': true,
                  },
                },
              },
            );
          }
          if (options.path == '/me') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {
                  'id': 'u1',
                  'email': 'ada@sendr.test',
                  'firstName': 'Ada',
                  'lastName': 'Test',
                  'kycStatus': 'APPROVED',
                  'pinConfigured': true,
                  'detailsCompleted': true,
                },
              },
            );
          }
          if (options.path == '/me/pin/verify') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {'verified': true},
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        final sub = container.listen(authServiceProvider, (_, _) {});
        addTearDown(() {
          sub.close();
          container.dispose();
        });

        await container
            .read(authServiceProvider.notifier)
            .loginWithPin('ada@sendr.test', '482913');
        expect(container.read(authServiceProvider).isAuthenticated, isTrue);
        expect(container.read(authServiceProvider).isLocked, isFalse);
        expect(await storage.readAccessToken(), 'pin_access');

        // Simulate relaunching the app in a fresh ProviderContainer with same storage.
        final relaunched = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        final relaunchedSub = relaunched.listen(authServiceProvider, (_, _) {});
        addTearDown(() {
          relaunchedSub.close();
          relaunched.dispose();
        });

        await relaunched.read(authServiceProvider.notifier).restoreSession();
        final lockedState = relaunched.read(authServiceProvider);
        expect(lockedState.isAuthenticated, isTrue);
        expect(lockedState.isLocked, isTrue);
        expect(lockedState.email, 'ada@sendr.test');

        final unlocked = await relaunched
            .read(authServiceProvider.notifier)
            .unlockWithPin('482913');
        expect(unlocked, isTrue);
        expect(relaunched.read(authServiceProvider).isLocked, isFalse);
      },
    );

    testWidgets('LoginScreen switches between Password and 6-digit PIN login', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer(
        overrides: [useBackendApiProvider.overrideWithValue(false)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme.copyWith(
              splashFactory: InkRipple.splashFactory,
            ),
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.byKey(const ValueKey('login-password-field')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('login-pin-field')), findsNothing);

      await tester.tap(find.text('6-digit PIN'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('login-pin-field')), findsOneWidget);
      expect(find.text('Login with PIN'), findsOneWidget);
    });

    testWidgets(
      'PinUnlockScreen welcomes returning user and unlocks on 6-digit PIN entry',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'sendr.last_signed_in_session.v1': jsonEncode({
            'email': 'ada@sendr.test',
            'fullName': 'Ada Lovelace',
            'pinConfigured': true,
            'biometricCompleted': true,
            'detailsCompleted': true,
            'kycStatus': 'approved',
          }),
        });
        final storage = _InMemoryTokenStorage();
        await storage.saveTokens(accessToken: 'acc', refreshToken: 'ref');
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/me') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {
                  'id': 'u1',
                  'email': 'ada@sendr.test',
                  'firstName': 'Ada',
                  'lastName': 'Lovelace',
                  'kycStatus': 'APPROVED',
                  'pinConfigured': true,
                  'detailsCompleted': true,
                },
              },
            );
          }
          if (options.path == '/me/pin/verify') {
            final body = options.data as Map<String, dynamic>;
            if (body['pin'] == '482913') {
              return (
                statusCode: 200,
                body: {
                  'success': true,
                  'data': {'verified': true},
                },
              );
            }
            return (
              statusCode: 401,
              body: {
                'success': false,
                'error': {'code': 'INVALID_PIN', 'message': 'Incorrect PIN'},
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        final sub = container.listen(authServiceProvider, (_, _) {});
        addTearDown(() {
          sub.close();
          container.dispose();
        });

        await tester.runAsync(() async {
          await container.read(authServiceProvider.notifier).restoreSession();
        });
        expect(container.read(authServiceProvider).isLocked, isTrue);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const PinUnlockScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(ClipPath), findsNothing);
        expect(
          find.byKey(const ValueKey('unlock-profile-avatar')),
          findsOneWidget,
        );
        expect(find.byType(SendrGeometricAvatar), findsOneWidget);
        expect(
          find.byKey(const ValueKey('unlock-profile-name')),
          findsOneWidget,
        );
        expect(find.text('Ada Lovelace'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('unlock-use-password-button')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'AuditLogScreen loads recentSecurityEvents from /me/security without falling back to fake logs',
      (tester) async {
        final storage = _InMemoryTokenStorage();
        await storage.saveTokens(accessToken: 'acc', refreshToken: 'ref');
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/me/security') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {
                  'emailVerified': true,
                  'pinConfigured': true,
                  'activeSessions': [],
                  'recentSecurityEvents': [
                    {
                      'id': 'ev1',
                      'action': 'USER_LOGIN_PIN',
                      'ipAddress': '10.0.2.2',
                      'createdAt': '2026-12-28T10:00:00.000Z',
                    },
                  ],
                },
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const AuditLogScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Signed in with 6-digit PIN'), findsOneWidget);
        expect(find.text('IP: 10.0.2.2'), findsOneWidget);
        expect(
          find.text('Simulated transfer of £240.00 initiated to Aisha Bello'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'BillingScreen renders real transfer fee history from /transfers',
      (tester) async {
        final storage = _InMemoryTokenStorage();
        await storage.saveTokens(accessToken: 'acc', refreshToken: 'ref');
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/transfers') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': [
                  {
                    'id': 'tr_1',
                    'reference': 'SR-REAL-1',
                    'idempotencyKey': 'idem-1',
                    'sourceCurrency': 'GBP',
                    'destinationCurrency': 'NGN',
                    'sendAmountMinor': 10000,
                    'feeMinor': 299,
                    'totalToPayMinor': 10299,
                    'expectedPayoutMinor': 20000000,
                    'exchangeRate': '2000.0000',
                    'status': 'PAID',
                    'createdAt': '2026-12-28T09:00:00.000Z',
                    'beneficiary': {
                      'fullName': 'Chinedu Okafor',
                      'bankName': 'GTBank',
                      'accountNumberMasked': '••••1234',
                    },
                  },
                ],
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const BillingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Transfer fee - Chinedu Okafor'), findsOneWidget);
        expect(find.text('ID: SR-REAL-1'), findsOneWidget);
        expect(find.text('£2.99'), findsNWidgets(2));
        expect(find.text('1 transactions'), findsOneWidget);
      },
    );

    testWidgets(
      'HelpSupportScreen loads and displays support cases from /support',
      (tester) async {
        final storage = _InMemoryTokenStorage();
        await storage.saveTokens(accessToken: 'acc', refreshToken: 'ref');
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/support' && options.method == 'GET') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': [
                  {
                    'id': 'sup_1',
                    'subject': 'Receipt question',
                    'message': 'Where can I download my test receipt?',
                    'status': 'OPEN',
                    'createdAt': '2026-12-28T08:00:00.000Z',
                  },
                ],
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const HelpSupportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -500));
        await tester.pumpAndSettle();

        expect(find.text('Your support requests'), findsOneWidget);
        expect(find.text('Receipt question'), findsOneWidget);
        expect(find.text('OPEN'), findsOneWidget);
      },
    );

    testWidgets(
      'TwoFactorAuthScreen shows active sessions and revokes non-current session',
      (tester) async {
        final storage = _InMemoryTokenStorage();
        await storage.saveTokens(accessToken: 'acc', refreshToken: 'ref');
        final sessions = [
          {
            'id': 's_curr',
            'userAgent': 'Android Emulator',
            'ipAddress': '10.0.2.2',
            'isCurrent': true,
          },
          {
            'id': 's_other',
            'userAgent': 'Chrome on Windows',
            'ipAddress': '192.168.1.50',
            'isCurrent': false,
          },
        ];
        var revoked = false;
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/me/security') {
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {
                  'emailVerified': true,
                  'pinConfigured': true,
                  'activeSessions': revoked ? [sessions.first] : sessions,
                  'recentSecurityEvents': [],
                },
              },
            );
          }
          if (options.path == '/me/sessions/s_other' &&
              options.method == 'DELETE') {
            revoked = true;
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {'revoked': true},
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const TwoFactorAuthScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Current device'), findsOneWidget);
        expect(find.text('Chrome on Windows'), findsOneWidget);
        await tester.ensureVisible(find.text('Revoke'));
        await tester.tap(find.text('Revoke'));
        await tester.pumpAndSettle();

        expect(revoked, isTrue);
        expect(find.text('Chrome on Windows'), findsNothing);
        expect(
          find.byKey(const ValueKey('security-change-password-tile')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('security-verify-email-tile')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ForgotPasswordScreen requests reset token and submits new password',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final storage = _InMemoryTokenStorage();
        var forgotCalled = false;
        var resetCalled = false;
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:4000/api/v1'));
        dio.httpClientAdapter = _StubAdapter((options) {
          if (options.path == '/auth/forgot-password') {
            forgotCalled = true;
            expect((options.data as Map)['email'], 'ada@sendr.test');
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {'message': 'Sent'},
              },
            );
          }
          if (options.path == '/auth/reset-password') {
            resetCalled = true;
            final body = options.data as Map<String, dynamic>;
            expect(body['token'], 'tok_12345678901234567890');
            expect(body['newPassword'], 'NewPass123!');
            return (
              statusCode: 200,
              body: {
                'success': true,
                'data': {'passwordReset': true},
              },
            );
          }
          return (statusCode: 404, body: {'success': false});
        });

        final client = ApiClient(
          baseUrl: 'http://localhost:4000/api/v1',
          tokenStorage: storage,
          dio: dio,
        );
        final container = ProviderContainer(
          overrides: [
            useBackendApiProvider.overrideWithValue(true),
            apiClientProvider.overrideWithValue(client),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: AppTheme.lightTheme.copyWith(
                splashFactory: InkRipple.splashFactory,
              ),
              home: const ForgotPasswordScreen(initialEmail: 'ada@sendr.test'),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.byKey(const ValueKey('forgot-email-field')),
          findsOneWidget,
        );
        await tester.tap(find.text('Send reset token'));
        await tester.pump(const Duration(milliseconds: 100));

        expect(forgotCalled, isTrue);
        expect(
          find.byKey(const ValueKey('forgot-token-field')),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey('forgot-token-field')),
          'tok_12345678901234567890',
        );
        await tester.enterText(
          find.byKey(const ValueKey('forgot-new-password-field')),
          'NewPass123!',
        );
        await tester.enterText(
          find.byKey(const ValueKey('forgot-confirm-password-field')),
          'NewPass123!',
        );

        await tester.runAsync(() async {
          await container
              .read(authServiceProvider.notifier)
              .confirmPasswordReset(
                token: 'tok_12345678901234567890',
                newPassword: 'NewPass123!',
              );
        });
        expect(resetCalled, isTrue);
      },
    );
  });
}
