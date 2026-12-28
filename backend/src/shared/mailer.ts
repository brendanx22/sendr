import nodemailer, { Transporter } from 'nodemailer';
import { Logger } from 'pino';
import { Env } from '../config/env';

export interface MailMessage {
  to: string;
  subject: string;
  text: string;
  html?: string;
}

export interface Mailer {
  sendMail(message: MailMessage): Promise<void>;
}

export class SmtpMailer implements Mailer {
  private readonly transporter: Transporter;
  private readonly from: string;
  private readonly logger: Logger;

  constructor(env: Env, logger: Logger) {
    this.from = env.SMTP_FROM;
    this.logger = logger;
    this.transporter = nodemailer.createTransport({
      host: env.SMTP_HOST,
      port: env.SMTP_PORT,
      secure: env.SMTP_SECURE,
      ...(env.SMTP_USER && env.SMTP_PASS
        ? { auth: { user: env.SMTP_USER, pass: env.SMTP_PASS } }
        : {}),
    });
  }

  async sendMail(message: MailMessage): Promise<void> {
    try {
      await this.transporter.sendMail({
        from: this.from,
        to: message.to,
        subject: message.subject,
        text: message.text,
        html: message.html,
      });
    } catch (error) {
      // Email delivery must never crash or block core API flows in dev when SMTP isn't running.
      this.logger.warn(
        { err: error, to: message.to, subject: message.subject },
        'Failed to deliver transactional email via SMTP'
      );
    }
  }
}

export class InMemoryMailer implements Mailer {
  public readonly sent: MailMessage[] = [];

  async sendMail(message: MailMessage): Promise<void> {
    this.sent.push(message);
  }
}
