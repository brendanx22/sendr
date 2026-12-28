import { BadRequestError, NotFoundError } from '../../shared/errors';
import {
  BankLookupProvider,
  ResolvedBankAccount,
  SupportedBank,
} from './bankLookup.provider';

const NIGERIAN_BANKS: SupportedBank[] = [
  { code: 'gtb', name: 'GTBank', countryCode: 'NG' },
  { code: 'zenith', name: 'Zenith Bank', countryCode: 'NG' },
  { code: 'access', name: 'Access Bank', countryCode: 'NG' },
  { code: 'firstbank', name: 'First Bank', countryCode: 'NG' },
  { code: 'uba', name: 'UBA', countryCode: 'NG' },
  { code: 'stanbic', name: 'Stanbic IBTC', countryCode: 'NG' },
  { code: 'fidelity', name: 'Fidelity Bank', countryCode: 'NG' },
  { code: 'kuda', name: 'Kuda Bank', countryCode: 'NG' },
];

const FIRST_NAMES = ['Chidi', 'Amara', 'Ngozi', 'Emeka', 'Funke', 'Ibrahim'];
const LAST_NAMES = ['Eze', 'Okafor', 'Bello', 'Adeyemi', 'Nwosu', 'Danladi'];

function deterministicMockName(bankCode: string, accountNumber: string): string {
  const seedInput = `${bankCode}:${accountNumber}`;
  let hash = 0;
  for (let i = 0; i < seedInput.length; i++) {
    hash = (hash * 31 + seedInput.charCodeAt(i)) >>> 0;
  }
  const first = FIRST_NAMES[hash % FIRST_NAMES.length];
  const last = LAST_NAMES[Math.floor(hash / 7) % LAST_NAMES.length];
  return `${first} ${last}`;
}

/**
 * Mock Nigerian bank directory and NUBAN name-enquiry adapter.
 */
export class MockBankLookupProvider implements BankLookupProvider {
  async listBanks(countryCode: string): Promise<SupportedBank[]> {
    const upper = countryCode.toUpperCase();
    if (upper === 'NG') {
      return NIGERIAN_BANKS;
    }
    return [];
  }

  async resolveAccountName(params: {
    countryCode: string;
    bankCode: string;
    accountNumber: string;
  }): Promise<ResolvedBankAccount> {
    const country = params.countryCode.toUpperCase();
    if (country !== 'NG') {
      throw new BadRequestError(
        `Bank verification is only enabled for Nigeria (NG) in this corridor`,
        'UNSUPPORTED_PAYOUT_COUNTRY'
      );
    }

    const bank = NIGERIAN_BANKS.find((b) => b.code === params.bankCode.toLowerCase());
    if (!bank) {
      throw new BadRequestError('Unsupported Nigerian bank code', 'INVALID_BANK_CODE');
    }

    if (!/^\d{10}$/.test(params.accountNumber)) {
      throw new BadRequestError(
        'Nigerian NUBAN account number must be exactly 10 digits',
        'INVALID_NUBAN'
      );
    }

    // Matches the Flutter app's QA convention: all-zero NUBAN simulates account not found.
    if (params.accountNumber === '0000000000') {
      throw new NotFoundError(
        'We could not find an account with that number.',
        'ACCOUNT_NOT_FOUND'
      );
    }

    // QA hook for payout-failure testing: accounts ending in 9999 resolve to a "Fail" recipient name.
    const accountName = params.accountNumber.endsWith('9999')
      ? 'Test Fail Recipient'
      : deterministicMockName(bank.code, params.accountNumber);

    return {
      bankCode: bank.code,
      bankName: bank.name,
      accountNumber: params.accountNumber,
      accountName,
      verified: true,
      isSimulated: true,
    };
  }
}
