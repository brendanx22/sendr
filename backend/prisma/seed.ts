import 'dotenv/config';
import { AccountStatus, KycStatus, UserRole } from '@prisma/client';
import { getEnv } from '../src/config/env';
import { disconnectPrisma, getPrisma } from '../src/config/prisma';
import { LedgerService } from '../src/modules/ledger/ledger.service';
import { hashSecret } from '../src/shared/crypto';

/**
 * Local development seed script.
 * Strictly blocked in production and creates ONLY synthetic test accounts.
 */
async function main(): Promise<void> {
  const env = getEnv();
  if (env.NODE_ENV === 'production') {
    throw new Error('Refusing to run dev seed in NODE_ENV=production');
  }

  const prisma = getPrisma();
  const ledgerService = new LedgerService();

  await prisma.$transaction(async (tx) => {
    await ledgerService.ensureSystemAccounts(tx);
  });

  const adminEmail = 'admin@sendr.local';
  const customerEmail = 'customer@sendr.local';
  const adminPasswordHash = await hashSecret('SendrAdminDev!2026');
  const customerPasswordHash = await hashSecret('SendrTestUser!2026');
  const customerPinHash = await hashSecret('482913');

  await prisma.user.upsert({
    where: { email: adminEmail },
    update: {},
    create: {
      email: adminEmail,
      passwordHash: adminPasswordHash,
      firstName: 'SendR',
      lastName: 'Admin',
      countryIso: 'GB',
      role: UserRole.ADMIN,
      accountStatus: AccountStatus.ACTIVE,
      kycStatus: KycStatus.APPROVED,
      emailVerifiedAt: new Date(),
      detailsCompletedAt: new Date(),
    },
  });

  const customer = await prisma.user.upsert({
    where: { email: customerEmail },
    update: {},
    create: {
      email: customerEmail,
      phone: '+447700900001',
      passwordHash: customerPasswordHash,
      pinHash: customerPinHash,
      firstName: 'Adaeze',
      lastName: 'TestUser',
      countryIso: 'GB',
      role: UserRole.CUSTOMER,
      accountStatus: AccountStatus.ACTIVE,
      kycStatus: KycStatus.APPROVED,
      emailVerifiedAt: new Date(),
      detailsCompletedAt: new Date(),
    },
  });

  const existingBen = await prisma.beneficiary.findFirst({
    where: { userId: customer.id, accountNumber: '0123456781', deletedAt: null },
  });
  if (!existingBen) {
    await prisma.beneficiary.create({
      data: {
        userId: customer.id,
        fullName: 'Aisha Bello (Test)',
        verifiedName: 'Aisha Bello (Test)',
        countryCode: 'NG',
        payoutMethod: 'BANK',
        bankCode: 'gtb',
        bankName: 'GTBank',
        accountNumber: '0123456781',
        relationship: 'Family',
        isFavourite: true,
      },
    });
  }

  console.log('Seeded synthetic dev accounts (simulation mode only):');
  console.log(`  Admin:    ${adminEmail} / SendrAdminDev!2026`);
  console.log(`  Customer: ${customerEmail} / SendrTestUser!2026 (PIN: 482913)`);
}

main()
  .catch((err) => {
    console.error(err);
    process.exit(1);
  })
  .finally(async () => {
    await disconnectPrisma();
  });
