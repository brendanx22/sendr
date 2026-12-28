-- CreateEnum
CREATE TYPE "FundingSourceType" AS ENUM ('CARD', 'BANK_ACCOUNT');

-- CreateEnum
CREATE TYPE "RecurringFrequency" AS ENUM ('WEEKLY', 'MONTHLY');

-- AlterTable
ALTER TABLE "User" ADD COLUMN     "simulatedBalanceMinor" BIGINT NOT NULL DEFAULT 1250558;

-- CreateTable
CREATE TABLE "FundingSource" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "type" "FundingSourceType" NOT NULL,
    "label" TEXT NOT NULL,
    "institution" TEXT,
    "currency" VARCHAR(3) NOT NULL DEFAULT 'GBP',
    "lastFour" VARCHAR(4) NOT NULL,
    "sortCodeMasked" VARCHAR(16),
    "expiryMonth" INTEGER,
    "expiryYear" INTEGER,
    "isDefault" BOOLEAN NOT NULL DEFAULT false,
    "isSimulated" BOOLEAN NOT NULL DEFAULT true,
    "deletedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "FundingSource_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "RecurringTransfer" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "beneficiaryId" TEXT NOT NULL,
    "sourceCurrency" VARCHAR(3) NOT NULL DEFAULT 'GBP',
    "destinationCurrency" VARCHAR(3) NOT NULL DEFAULT 'NGN',
    "sendAmountMinor" BIGINT NOT NULL,
    "frequency" "RecurringFrequency" NOT NULL,
    "nextRunAt" TIMESTAMP(3) NOT NULL,
    "isActive" BOOLEAN NOT NULL DEFAULT true,
    "isSimulated" BOOLEAN NOT NULL DEFAULT true,
    "purpose" TEXT NOT NULL DEFAULT 'Family support',
    "deletedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "RecurringTransfer_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "FundingSource_userId_deletedAt_idx" ON "FundingSource"("userId", "deletedAt");

-- CreateIndex
CREATE INDEX "FundingSource_userId_isDefault_idx" ON "FundingSource"("userId", "isDefault");

-- CreateIndex
CREATE INDEX "RecurringTransfer_userId_deletedAt_createdAt_idx" ON "RecurringTransfer"("userId", "deletedAt", "createdAt");

-- CreateIndex
CREATE INDEX "RecurringTransfer_userId_isActive_idx" ON "RecurringTransfer"("userId", "isActive");

-- AddForeignKey
ALTER TABLE "FundingSource" ADD CONSTRAINT "FundingSource_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "RecurringTransfer" ADD CONSTRAINT "RecurringTransfer_userId_fkey" FOREIGN KEY ("userId") REFERENCES "User"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "RecurringTransfer" ADD CONSTRAINT "RecurringTransfer_beneficiaryId_fkey" FOREIGN KEY ("beneficiaryId") REFERENCES "Beneficiary"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
