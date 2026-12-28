export function buildOpenApiSpec(apiPrefix: string): Record<string, unknown> {
  const bearerSecurity = [{ bearerAuth: [] }];

  return {
    openapi: '3.0.3',
    info: {
      title: 'SendR API',
      version: '0.1.0',
      description:
        'SendR UK -> Nigeria international remittance backend (modular monolith). Running strictly in SIMULATION MODE — no real money movement.',
    },
    servers: [
      {
        url: '/',
        description: 'Local development server',
      },
    ],
    tags: [
      { name: 'Health', description: 'Liveness and readiness probes' },
      { name: 'Auth', description: 'Authentication, email verification, password reset & sessions' },
      { name: 'Users', description: 'Customer profile, security overview, and transfer PIN' },
      { name: 'KYC', description: 'Simulated identity verification (mock provider, not real compliance)' },
      { name: 'Beneficiaries', description: 'Nigerian recipients and NUBAN account verification' },
      { name: 'Funding', description: 'Simulated GBP bank/card funding sources & sandbox wallet balance' },
      { name: 'Recurring', description: 'Scheduled recurring transfer rules (rates locked at execution only)' },
      { name: 'Quotes', description: 'Simulated GBP -> NGN quotes, fees, and expiry (mock rates)' },
      { name: 'Transfers', description: 'Simulated remittance lifecycle, state machine, and receipts' },
      { name: 'Notifications', description: 'In-app customer notifications' },
      { name: 'Webhooks', description: 'HMAC-signed partner webhook callbacks with replay protection' },
      { name: 'Support', description: 'Customer support cases' },
      { name: 'Admin', description: 'RBAC-restricted internal operations & compliance endpoints' },
    ],
    components: {
      securitySchemes: {
        bearerAuth: {
          type: 'http',
          scheme: 'bearer',
          bearerFormat: 'JWT',
        },
      },
      schemas: {
        ErrorResponse: {
          type: 'object',
          properties: {
            success: { type: 'boolean', example: false },
            error: {
              type: 'object',
              properties: {
                code: { type: 'string', example: 'VALIDATION_ERROR' },
                message: { type: 'string' },
                details: { nullable: true },
              },
            },
            meta: {
              type: 'object',
              properties: {
                requestId: { type: 'string' },
                simulationMode: { type: 'boolean', example: true },
                timestamp: { type: 'string', format: 'date-time' },
              },
            },
          },
        },
      },
    },
    paths: {
      '/health': {
        get: {
          tags: ['Health'],
          summary: 'Service liveness check',
          responses: { '200': { description: 'Backend process is running' } },
        },
      },
      '/health/ready': {
        get: {
          tags: ['Health'],
          summary: 'Readiness check including PostgreSQL connectivity',
          responses: {
            '200': { description: 'Service and database are ready' },
            '503': { description: 'Database unavailable' },
          },
        },
      },
      [`${apiPrefix}`]: {
        get: {
          tags: ['Health'],
          summary: 'API v1 metadata and active phase status',
          responses: { '200': { description: 'API index' } },
        },
      },
      [`${apiPrefix}/auth/register`]: {
        post: {
          tags: ['Auth'],
          summary: 'Register a new SendR customer account',
          requestBody: {
            required: true,
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  required: ['firstName', 'lastName', 'email', 'password', 'acceptTerms'],
                  properties: {
                    firstName: { type: 'string', example: 'Chidi' },
                    lastName: { type: 'string', example: 'Okafor' },
                    email: { type: 'string', format: 'email' },
                    phone: { type: 'string', example: '+447700900123' },
                    password: { type: 'string', minLength: 8 },
                    countryIso: { type: 'string', default: 'GB' },
                    acceptTerms: { type: 'boolean', example: true },
                    acknowledgeSimulation: { type: 'boolean', default: true },
                  },
                },
              },
            },
          },
          responses: {
            '201': { description: 'Account registered with session tokens' },
            '409': { description: 'Email or phone already in use' },
          },
        },
      },
      [`${apiPrefix}/auth/login`]: {
        post: {
          tags: ['Auth'],
          summary: 'Authenticate with email and password',
          requestBody: {
            required: true,
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  required: ['email', 'password'],
                  properties: {
                    email: { type: 'string', format: 'email' },
                    password: { type: 'string' },
                  },
                },
              },
            },
          },
          responses: {
            '200': { description: 'Login successful' },
            '401': { description: 'Invalid credentials' },
            '429': { description: 'Account temporarily locked after failed attempts' },
          },
        },
      },
      [`${apiPrefix}/auth/login-pin`]: {
        post: {
          tags: ['Auth'],
          summary: 'Authenticate with email and configured 6-digit PIN',
          requestBody: {
            required: true,
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  required: ['email', 'pin'],
                  properties: {
                    email: { type: 'string', format: 'email' },
                    pin: { type: 'string', pattern: '^\\d{6}$' },
                  },
                },
              },
            },
          },
          responses: {
            '200': { description: 'PIN login successful' },
            '401': { description: 'Invalid email or PIN' },
            '429': { description: 'Account/PIN temporarily locked after failed attempts' },
          },
        },
      },
      [`${apiPrefix}/auth/refresh`]: {
        post: {
          tags: ['Auth'],
          summary: 'Rotate refresh token and issue a fresh access token',
          requestBody: {
            required: true,
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  required: ['refreshToken'],
                  properties: { refreshToken: { type: 'string' } },
                },
              },
            },
          },
          responses: {
            '200': { description: 'New token pair issued' },
            '401': { description: 'Invalid, expired, or reused refresh token' },
          },
        },
      },
      [`${apiPrefix}/auth/logout`]: {
        post: {
          tags: ['Auth'],
          security: bearerSecurity,
          summary: 'Revoke current session (or all sessions)',
          responses: { '200': { description: 'Session revoked' } },
        },
      },
      [`${apiPrefix}/auth/verify-email`]: {
        post: {
          tags: ['Auth'],
          summary: 'Verify customer email address with verification token',
          responses: { '200': { description: 'Email verified' } },
        },
      },
      [`${apiPrefix}/auth/resend-verification`]: {
        post: {
          tags: ['Auth'],
          security: bearerSecurity,
          summary: 'Resend verification email',
          responses: { '200': { description: 'Verification email sent' } },
        },
      },
      [`${apiPrefix}/auth/forgot-password`]: {
        post: {
          tags: ['Auth'],
          summary: 'Request a password reset email',
          responses: { '200': { description: 'Generic confirmation returned' } },
        },
      },
      [`${apiPrefix}/auth/reset-password`]: {
        post: {
          tags: ['Auth'],
          summary: 'Complete password reset using reset token',
          responses: { '200': { description: 'Password updated and sessions revoked' } },
        },
      },
      [`${apiPrefix}/me`]: {
        get: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Get authenticated customer profile',
          responses: { '200': { description: 'Customer profile' } },
        },
        patch: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Update authenticated customer profile',
          responses: { '200': { description: 'Updated profile' } },
        },
      },
      [`${apiPrefix}/me/security`]: {
        get: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Get active sessions and recent security audit events',
          responses: { '200': { description: 'Security overview' } },
        },
      },
      [`${apiPrefix}/me/sessions/{id}`]: {
        delete: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Revoke a specific session',
          parameters: [
            {
              name: 'id',
              in: 'path',
              required: true,
              schema: { type: 'string', format: 'uuid' },
            },
          ],
          responses: { '200': { description: 'Session revoked' } },
        },
      },
      [`${apiPrefix}/me/pin`]: {
        post: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Set or change 6-digit transfer PIN',
          responses: { '200': { description: 'PIN configured' } },
        },
      },
      [`${apiPrefix}/me/pin/verify`]: {
        post: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Verify 6-digit transfer PIN',
          responses: {
            '200': { description: 'PIN verified' },
            '401': { description: 'Incorrect PIN' },
            '429': { description: 'PIN temporarily locked' },
          },
        },
      },
      [`${apiPrefix}/me/change-password`]: {
        post: {
          tags: ['Users'],
          security: bearerSecurity,
          summary: 'Change current password while signed in',
          responses: {
            '200': { description: 'Password updated' },
            '400': { description: 'Invalid password input' },
            '401': { description: 'Current password is incorrect' },
          },
        },
      },
      [`${apiPrefix}/kyc/status`]: {
        get: {
          tags: ['KYC'],
          security: bearerSecurity,
          summary: 'Get current simulated KYC status and latest check',
          responses: { '200': { description: 'KYC status summary' } },
        },
      },
      [`${apiPrefix}/kyc/checks`]: {
        get: {
          tags: ['KYC'],
          security: bearerSecurity,
          summary: 'List identity verification check history',
          responses: { '200': { description: 'Check list' } },
        },
        post: {
          tags: ['KYC'],
          security: bearerSecurity,
          summary: 'Submit simulated identity verification check',
          responses: {
            '201': { description: 'Verification check recorded' },
            '409': { description: 'Check already pending or approved' },
          },
        },
      },
      [`${apiPrefix}/beneficiaries/banks`]: {
        get: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'List supported payout banks for a receive country (e.g. NG)',
          parameters: [
            { name: 'country', in: 'query', schema: { type: 'string', default: 'NG' } },
          ],
          responses: { '200': { description: 'Bank directory' } },
        },
      },
      [`${apiPrefix}/beneficiaries/resolve-account`]: {
        post: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'Resolve Nigerian NUBAN account holder name (mock)',
          responses: {
            '200': { description: 'Account resolved' },
            '404': { description: 'Account not found' },
          },
        },
      },
      [`${apiPrefix}/beneficiaries`]: {
        get: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'List customer saved beneficiaries',
          responses: { '200': { description: 'Beneficiaries list' } },
        },
        post: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'Validate NUBAN and save a new Nigerian beneficiary',
          responses: {
            '201': { description: 'Beneficiary created' },
            '409': { description: 'Duplicate bank account for this user' },
          },
        },
      },
      [`${apiPrefix}/beneficiaries/{id}`]: {
        get: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'Get a single beneficiary owned by the authenticated customer',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Beneficiary details' }, '404': { description: 'Not found' } },
        },
        patch: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'Update permitted beneficiary details (fullName, relationship, isFavourite)',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Beneficiary updated' } },
        },
        delete: {
          tags: ['Beneficiaries'],
          security: bearerSecurity,
          summary: 'Soft-delete a beneficiary',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Beneficiary deleted' } },
        },
      },
      [`${apiPrefix}/quotes/rate`]: {
        get: {
          tags: ['Quotes'],
          security: bearerSecurity,
          summary: 'Get current simulated GBP -> NGN rate, fee rules, and customer daily limits',
          responses: { '200': { description: 'Simulated rate and corridor limits' } },
        },
      },
      [`${apiPrefix}/quotes`]: {
        post: {
          tags: ['Quotes'],
          security: bearerSecurity,
          summary: 'Create a 10-minute simulated GBP -> NGN quote using integer minor units',
          requestBody: {
            required: true,
            content: {
              'application/json': {
                schema: {
                  type: 'object',
                  required: ['sendAmountMinor'],
                  properties: {
                    sendAmountMinor: { type: 'integer', example: 5000, description: 'Amount in GBP pence (5000 = £50.00)' },
                    sourceCurrency: { type: 'string', default: 'GBP' },
                    destinationCurrency: { type: 'string', default: 'NGN' },
                  },
                },
              },
            },
          },
          responses: {
            '201': { description: 'Quote created' },
            '422': { description: 'Amount outside corridor or daily limits' },
          },
        },
      },
      [`${apiPrefix}/quotes/{id}`]: {
        get: {
          tags: ['Quotes'],
          security: bearerSecurity,
          summary: 'Retrieve a previously generated quote and its expiry status',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Quote snapshot' }, '404': { description: 'Not found' } },
        },
      },
      [`${apiPrefix}/transfers`]: {
        post: {
          tags: ['Transfers'],
          security: bearerSecurity,
          summary: 'Initiate an idempotent simulated GBP -> NGN transfer (requires approved KYC)',
          responses: {
            '201': { description: 'Transfer created' },
            '200': { description: 'Idempotent replay returning existing transfer' },
            '403': { description: 'KYC not approved or account restricted' },
            '422': { description: 'Expired quote, missing source of funds, or limit exceeded' },
          },
        },
        get: {
          tags: ['Transfers'],
          security: bearerSecurity,
          summary: 'List customer transfer history',
          responses: { '200': { description: 'Transfers list' } },
        },
      },
      [`${apiPrefix}/transfers/{id}`]: {
        get: {
          tags: ['Transfers'],
          security: bearerSecurity,
          summary: 'Get transfer snapshot, state transition timeline, and attempts',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Transfer detail' }, '404': { description: 'Not found' } },
        },
      },
      [`${apiPrefix}/transfers/{id}/receipt`]: {
        get: {
          tags: ['Transfers'],
          security: bearerSecurity,
          summary: 'Get simulated transfer receipt',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Simulated receipt' } },
        },
      },
      [`${apiPrefix}/transfers/{id}/cancel`]: {
        post: {
          tags: ['Transfers'],
          security: bearerSecurity,
          summary: 'Cancel a pre-funded transfer',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Transfer cancelled' } },
        },
      },
      [`${apiPrefix}/notifications`]: {
        get: {
          tags: ['Notifications'],
          security: bearerSecurity,
          summary: 'List in-app notifications for the authenticated customer',
          responses: { '200': { description: 'Notifications list' } },
        },
      },
      [`${apiPrefix}/notifications/read-all`]: {
        post: {
          tags: ['Notifications'],
          security: bearerSecurity,
          summary: 'Mark all notifications as read',
          responses: { '200': { description: 'Marked all read' } },
        },
      },
      [`${apiPrefix}/notifications/{id}/read`]: {
        patch: {
          tags: ['Notifications'],
          security: bearerSecurity,
          summary: 'Mark a notification as read',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Marked read' } },
        },
      },
      [`${apiPrefix}/webhooks/{provider}`]: {
        post: {
          tags: ['Webhooks'],
          summary: 'Receive HMAC-SHA256 signed partner webhook event with replay protection',
          parameters: [
            { name: 'provider', in: 'path', required: true, schema: { type: 'string', enum: ['mock_payment', 'mock_payout'] } },
          ],
          responses: {
            '200': { description: 'Event processed (or duplicate safely ignored)' },
            '401': { description: 'Invalid signature or stale timestamp' },
          },
        },
      },
      [`${apiPrefix}/support`]: {
        post: {
          tags: ['Support'],
          security: bearerSecurity,
          summary: 'Open a customer support case',
          responses: { '201': { description: 'Support case created' } },
        },
        get: {
          tags: ['Support'],
          security: bearerSecurity,
          summary: 'List authenticated customer support cases',
          responses: { '200': { description: 'Support case list' } },
        },
      },
      [`${apiPrefix}/support/{id}`]: {
        get: {
          tags: ['Support'],
          security: bearerSecurity,
          summary: 'Get details of a single customer support case',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Support case details' } },
        },
      },
      [`${apiPrefix}/admin/users`]: {
        get: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'List and filter customers (ADMIN / COMPLIANCE)',
          responses: { '200': { description: 'Safe user summaries' }, '403': { description: 'Forbidden' } },
        },
      },
      [`${apiPrefix}/admin/users/{id}/status`]: {
        patch: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Update customer account status (ADMIN only)',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Account status updated' }, '403': { description: 'Forbidden' } },
        },
      },
      [`${apiPrefix}/admin/transfers`]: {
        get: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Monitor customer transfers (ADMIN / COMPLIANCE)',
          responses: { '200': { description: 'Transfer monitoring list' } },
        },
      },
      [`${apiPrefix}/admin/reviews`]: {
        get: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Inspect manual risk review, KYC review, and failed transfer queues',
          responses: { '200': { description: 'Operations review queues' } },
        },
      },
      [`${apiPrefix}/admin/reviews/{id}/resolve`]: {
        post: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Approve or reject-and-refund a manual review risk case',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Risk case resolved' } },
        },
      },
      [`${apiPrefix}/admin/kyc/{checkId}/decision`]: {
        post: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Approve or reject a pending/review KYC check',
          parameters: [
            { name: 'checkId', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'KYC check updated' } },
        },
      },
      [`${apiPrefix}/admin/support`]: {
        get: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'List all customer support cases (ADMIN / COMPLIANCE)',
          responses: { '200': { description: 'Support cases' } },
        },
      },
      [`${apiPrefix}/admin/support/{id}`]: {
        patch: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Assign and update a support case status',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Support case updated' } },
        },
      },
      [`${apiPrefix}/admin/audit-events`]: {
        get: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Query immutable audit event log (ADMIN / COMPLIANCE)',
          responses: { '200': { description: 'Audit event records' } },
        },
      },
      [`${apiPrefix}/admin/reconciliation`]: {
        get: {
          tags: ['Admin'],
          security: bearerSecurity,
          summary: 'Run double-entry ledger reconciliation report (ADMIN / COMPLIANCE)',
          responses: { '200': { description: 'Ledger reconciliation report' } },
        },
      },
      [`${apiPrefix}/funding-sources`]: {
        get: {
          tags: ['Funding'],
          security: bearerSecurity,
          summary: 'List saved UK bank & card funding sources',
          responses: { '200': { description: 'List of funding sources' } },
        },
        post: {
          tags: ['Funding'],
          security: bearerSecurity,
          summary: 'Add a UK GBP bank account (sort code + account) or debit card funding source',
          responses: { '201': { description: 'Funding source saved' } },
        },
      },
      [`${apiPrefix}/funding-sources/{id}/default`]: {
        patch: {
          tags: ['Funding'],
          security: bearerSecurity,
          summary: 'Set a funding source as default',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Default funding source updated' } },
        },
      },
      [`${apiPrefix}/funding-sources/{id}`]: {
        delete: {
          tags: ['Funding'],
          security: bearerSecurity,
          summary: 'Remove a funding source',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Funding source removed' } },
        },
      },
      [`${apiPrefix}/wallet/balance`]: {
        get: {
          tags: ['Funding'],
          security: bearerSecurity,
          summary: 'Get simulated GBP wallet balance (minor units)',
          responses: { '200': { description: 'Simulated wallet balance' } },
        },
      },
      [`${apiPrefix}/wallet/top-up`]: {
        post: {
          tags: ['Funding'],
          security: bearerSecurity,
          summary: 'Add simulated test GBP pence to the sandbox wallet balance',
          responses: { '200': { description: 'Simulated wallet topped up' } },
        },
      },
      [`${apiPrefix}/recurring`]: {
        get: {
          tags: ['Recurring'],
          security: bearerSecurity,
          summary: 'List recurring transfer rules',
          responses: { '200': { description: 'Recurring transfers list' } },
        },
        post: {
          tags: ['Recurring'],
          security: bearerSecurity,
          summary: 'Create a recurring transfer rule (rates locked at execution time only)',
          responses: { '201': { description: 'Recurring transfer created' } },
        },
      },
      [`${apiPrefix}/recurring/{id}`]: {
        patch: {
          tags: ['Recurring'],
          security: bearerSecurity,
          summary: 'Update or pause/resume a recurring transfer rule',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Recurring transfer updated' } },
        },
        delete: {
          tags: ['Recurring'],
          security: bearerSecurity,
          summary: 'Delete a recurring transfer rule',
          parameters: [
            { name: 'id', in: 'path', required: true, schema: { type: 'string', format: 'uuid' } },
          ],
          responses: { '200': { description: 'Recurring transfer deleted' } },
        },
      },
    },
  };
}
