export interface SupportedBank {
  code: string;
  name: string;
  countryCode: string;
}

export interface ResolvedBankAccount {
  bankCode: string;
  bankName: string;
  accountNumber: string;
  accountName: string;
  verified: boolean;
  isSimulated: boolean;
}

export interface BankLookupProvider {
  listBanks(countryCode: string): Promise<SupportedBank[]>;
  resolveAccountName(params: {
    countryCode: string;
    bankCode: string;
    accountNumber: string;
  }): Promise<ResolvedBankAccount>;
}
