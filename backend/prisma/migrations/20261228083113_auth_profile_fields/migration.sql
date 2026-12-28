-- AlterTable
ALTER TABLE "User" ADD COLUMN     "detailsCompletedAt" TIMESTAMP(3),
ADD COLUMN     "failedLoginAttempts" INTEGER NOT NULL DEFAULT 0,
ADD COLUMN     "gender" VARCHAR(16),
ADD COLUMN     "loginLockedUntil" TIMESTAMP(3),
ADD COLUMN     "nationalityIso" VARCHAR(2);
