import { Notification, NotificationChannel, Prisma, PrismaClient } from '@prisma/client';
import { Logger } from 'pino';
import { NotFoundError } from '../../shared/errors';
import { Mailer } from '../../shared/mailer';

function toNotificationDto(n: Notification) {
  return {
    id: n.id,
    type: n.type,
    title: n.title,
    message: n.message,
    channel: n.channel,
    metadata: n.metadata,
    readAt: n.readAt,
    isRead: n.readAt !== null,
    createdAt: n.createdAt,
  };
}

export class NotificationsService {
  constructor(
    private readonly prisma: PrismaClient,
    private readonly mailer: Mailer,
    private readonly logger: Logger
  ) {}

  async list(userId: string) {
    const items = await this.prisma.notification.findMany({
      where: { userId },
      orderBy: { createdAt: 'desc' },
      take: 50,
    });
    return items.map(toNotificationDto);
  }

  async markRead(userId: string, notificationId: string) {
    const existing = await this.prisma.notification.findFirst({
      where: { id: notificationId, userId },
    });
    if (!existing) {
      throw new NotFoundError('Notification not found', 'NOTIFICATION_NOT_FOUND');
    }
    const updated = await this.prisma.notification.update({
      where: { id: notificationId },
      data: { readAt: existing.readAt ?? new Date() },
    });
    return toNotificationDto(updated);
  }

  async markAllRead(userId: string) {
    await this.prisma.notification.updateMany({
      where: { userId, readAt: null },
      data: { readAt: new Date() },
    });
    return { markedAllRead: true };
  }

  /**
   * Dispatches in-app notification + best-effort email.
   * Notification failures must never fail or roll back a financial transaction.
   */
  async notifyTransferUpdate(params: {
    userId: string;
    email: string;
    type: string;
    title: string;
    message: string;
    metadata?: Record<string, unknown>;
  }): Promise<void> {
    try {
      await this.prisma.notification.create({
        data: {
          userId: params.userId,
          type: params.type,
          title: params.title,
          message: params.message,
          channel: NotificationChannel.IN_APP,
          metadata: params.metadata as Prisma.InputJsonValue | undefined,
        },
      });
    } catch (error) {
      this.logger.warn(
        { err: error, userId: params.userId, type: params.type },
        'Failed to store in-app notification'
      );
    }

    try {
      await this.mailer.sendMail({
        to: params.email,
        subject: `${params.title} (Test Mode)`,
        text: `${params.message}\n\nNote: SendR is running in pre-launch simulation mode.`,
      });
    } catch (error) {
      this.logger.warn(
        { err: error, userId: params.userId, type: params.type },
        'Failed to dispatch email notification'
      );
    }
  }
}
